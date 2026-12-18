Source of <https://www.arnavion.dev/>


# Pre-requisites

```sh
zypper in --no-recommends pandoc sassc
```


# Build

```sh
./build.sh
```

```sh
inotifywait --event CLOSE_WRITE --monitor --recursive ./src | while read -r line; do echo "[$line]"; while read -r -t 1 line_; do :; done; ./build.sh; done
```


# Deploy locally

```sh
python3 -m http.server 8080 -d out
```


# Deploy to AWS

```sh
./build.sh publish
```


# Setup

```sh
DOMAIN_NAME='arnavion.dev'
AWS_REGION='us-west-2'
AWS_WWW_NAME='www-arnavion-dev'
AWS_WWW_BUCKET_NAME='www-arnavion-dev'
AWS_LOG_GROUP_NAME='/aws/cloudfront/www-arnavion-dev'

AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"


# DNS (Route 53)
hosted_zone_id="$(
    aws route53 create-hosted-zone \
        --name "$DOMAIN_NAME" --caller-reference "$DOMAIN_NAME-$(date +%s)" \
        --query 'HostedZone.Id' --output text |
        sed -Ee 's|^/hostedzone/||'
)"


# Storage (S3)
aws s3api create-bucket \
    --region "$AWS_REGION" --bucket "$AWS_WWW_BUCKET_NAME" \
    --create-bucket-configuration "LocationConstraint=$AWS_REGION"

# Certificate (ACM)
acm_certificate_arn="$(
    aws acm request-certificate --region us-east-1 \
        --domain-name "$DOMAIN_NAME" --subject-alternative-names "$DOMAIN_NAME" "*.$DOMAIN_NAME" \
        --key-algorithm 'EC_secp384r1' \
        --options 'Export=ENABLED' \
        --validation-method 'DNS' \
        --query CertificateArn --output text
)"
while :; do
    validation_record="$(
        aws acm describe-certificate --region us-east-1 --certificate-arn "$acm_certificate_arn" \
            --query 'Certificate.DomainValidationOptions[0].ResourceRecord' --output json
    )"
    if [ "$validation_record" != 'null' ]; then
        break
    fi
    sleep 5
done
aws route53 change-resource-record-sets --hosted-zone-id "$hosted_zone_id" --change-batch "$(
    <<< "$validation_record" jq '{
        "Changes": [{
            "Action": "UPSERT",
            "ResourceRecordSet": {
                "Name": .Name,
                "Type": .Type,
                "TTL": 300,
                "ResourceRecords": [{ "Value": .Value }]
            }
        }]
    }'
)"
aws acm wait certificate-validated --region us-east-1 --certificate-arn "$acm_certificate_arn"


# CDN (CloudFront)
origin_access_control_id="$(
    aws cloudfront create-origin-access-control \
        --origin-access-control-config "Name=$AWS_WWW_NAME,SigningProtocol=sigv4,SigningBehavior=always,OriginAccessControlOriginType=s3" \
        --query 'OriginAccessControl.Id' --output text
)"
for event_type in 'viewer-request' 'viewer-response'; do
    aws cloudfront create-function --name "$AWS_WWW_NAME-$event_type" \
        --function-config 'Comment=,Runtime=cloudfront-js-2.0' \
        --function-code "fileb://$PWD/cloudfront-$event_type.js"
    aws cloudfront publish-function --name "$AWS_WWW_NAME-$event_type" \
        --if-match "$(aws cloudfront describe-function --name "$AWS_WWW_NAME-$event_type" --query ETag --output text)"
done
viewer_request_function_arn="$(
    aws cloudfront describe-function --name "$AWS_WWW_NAME-viewer-request" --stage LIVE \
        --query 'FunctionSummary.FunctionMetadata.FunctionARN' --output text
)"
viewer_response_function_arn="$(
    aws cloudfront describe-function --name "$AWS_WWW_NAME-viewer-response" --stage LIVE \
        --query 'FunctionSummary.FunctionMetadata.FunctionARN' --output text
)"
response_headers_policy_id="$(
    aws cloudfront create-response-headers-policy \
        --response-headers-policy-config "$(
            jq --null-input --arg NAME "$AWS_WWW_NAME" '{
                "Name": $NAME,
                "CorsConfig": {
                    "AccessControlAllowOrigins": { "Quantity": 1, "Items": ["*"] },
                    "AccessControlAllowHeaders": { "Quantity": 1, "Items": ["*"] },
                    "AccessControlAllowMethods": { "Quantity": 2, "Items": ["GET", "HEAD"] },
                    "AccessControlAllowCredentials": false,
                    "OriginOverride": true
                },
                "SecurityHeadersConfig": {
                    "ContentSecurityPolicy": { "ContentSecurityPolicy": "default-src '\''none'\''", "Override": true }
                }
            }'
        )" \
        --query 'ResponseHeadersPolicy.Id' --output text
)"
# Ref: https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/using-managed-cache-policies.html#managed-cache-caching-optimized
cache_policy_id="$(
    aws cloudfront list-cache-policies --type managed \
        --query "CachePolicyList.Items[?CachePolicy.CachePolicyConfig.Name == 'Managed-CachingOptimized'].CachePolicy.Id | [0]" --output text
)"
read -r distribution_id distribution_domain_name < <(
    aws cloudfront create-distribution \
        --distribution-config "$(
            jq --null-input \
                --arg CALLER_REFERENCE "$AWS_WWW_NAME-$(date +%s)" \
                --arg DOMAIN_NAME "$DOMAIN_NAME" \
                --arg BUCKET_DOMAIN_NAME "$AWS_WWW_BUCKET_NAME.s3.$AWS_REGION.amazonaws.com" \
                --arg ORIGIN_ACCESS_CONTROL_ID "$origin_access_control_id" \
                --arg RESPONSE_HEADERS_POLICY_ID "$response_headers_policy_id" \
                --arg VIEWER_REQUEST_FUNCTION_ARN "$viewer_request_function_arn" \
                --arg VIEWER_RESPONSE_FUNCTION_ARN "$viewer_response_function_arn" \
                --arg CACHE_POLICY_ID "$cache_policy_id" \
                --arg ACM_CERTIFICATE_ARN "$acm_certificate_arn" \
                '{
                    "CallerReference": $CALLER_REFERENCE,
                    "Comment": "",
                    "Enabled": true,
                    "Aliases": { "Quantity": 2, "Items": [$DOMAIN_NAME, "www.\($DOMAIN_NAME)"] },
                    "DefaultRootObject": "index.html",
                    "HttpVersion": "http2and3",
                    "IsIPV6Enabled": true,
                    "Origins": {
                        "Quantity": 1,
                        "Items": [{
                            "Id": "s3",
                            "DomainName": $BUCKET_DOMAIN_NAME,
                            "S3OriginConfig": { "OriginAccessIdentity": "" },
                            "OriginAccessControlId": $ORIGIN_ACCESS_CONTROL_ID
                        }]
                    },
                    "DefaultCacheBehavior": {
                        "TargetOriginId": "s3",
                        "ViewerProtocolPolicy": "https-only",
                        "Compress": true,
                        "CachePolicyId": $CACHE_POLICY_ID,
                        "ResponseHeadersPolicyId": $RESPONSE_HEADERS_POLICY_ID,
                        "AllowedMethods": {
                            "Quantity": 2,
                            "Items": ["GET", "HEAD"],
                            "CachedMethods": { "Quantity": 2, "Items": ["GET", "HEAD"] }
                        },
                        "FunctionAssociations": {
                            "Quantity": 2,
                            "Items": [
                                { "FunctionARN": $VIEWER_REQUEST_FUNCTION_ARN, "EventType": "viewer-request" },
                                { "FunctionARN": $VIEWER_RESPONSE_FUNCTION_ARN, "EventType": "viewer-response" }
                            ]
                        }
                    },
                    "ViewerCertificate": {
                        "ACMCertificateArn": $ACM_CERTIFICATE_ARN,
                        "SSLSupportMethod": "sni-only",
                        "MinimumProtocolVersion": "TLSv1.2_2021"
                    }
                }'
        )" \
        --query 'Distribution.[Id, DomainName]' --output text
)
aws s3api put-bucket-policy --bucket "$AWS_WWW_BUCKET_NAME" --policy "$(
    jq --null-input \
        --arg BUCKET_ARN "arn:aws:s3:::$AWS_WWW_BUCKET_NAME" \
        --arg DISTRIBUTION_ARN "arn:aws:cloudfront::$AWS_ACCOUNT_ID:distribution/$distribution_id" \
        '{
            "Version": "2012-10-17",
            "Statement": [{
                "Effect": "Allow",
                "Principal": { "Service": "cloudfront.amazonaws.com" },
                "Action": ["s3:GetObject", "s3:ListBucket"],
                "Resource": [$BUCKET_ARN, "\($BUCKET_ARN)/*"],
                "Condition": { "StringEquals": { "AWS:SourceArn": $DISTRIBUTION_ARN } }
            }, {
                "Effect": "Deny",
                "Principal": "*",
                "Action": "s3:*",
                "Resource": [$BUCKET_ARN, "\($BUCKET_ARN)/*"],
                "Condition": { "Bool": { "aws:SecureTransport": "false" } }
            }, {
                "Effect": "Deny",
                "Principal": "*",
                "Action": "s3:*",
                "Resource": [$BUCKET_ARN, "\($BUCKET_ARN)/*"],
                "Condition": { "NumericLessThan": { "s3:TlsVersion": "1.3" } }
            }]
        }'
)"


# Access logs (CloudWatch)
aws logs create-log-group --region us-east-1 --log-group-name "$AWS_LOG_GROUP_NAME"
aws logs put-retention-policy --region us-east-1 --log-group-name "$AWS_LOG_GROUP_NAME" --retention-in-days 30
aws logs put-delivery-source --region us-east-1 \
    --name "$AWS_WWW_NAME" --log-type ACCESS_LOGS \
    --resource-arn "arn:aws:cloudfront::$AWS_ACCOUNT_ID:distribution/$distribution_id"
delivery_destination_arn="$(
    aws logs put-delivery-destination --region us-east-1 \
        --name "$AWS_WWW_NAME-cwl" --output-format json \
        --delivery-destination-configuration "destinationResourceArn=arn:aws:logs:us-east-1:$AWS_ACCOUNT_ID:log-group:$AWS_LOG_GROUP_NAME" \
        --query 'deliveryDestination.arn' --output text
)"
aws logs create-delivery --region us-east-1 \
    --delivery-source-name "$AWS_WWW_NAME" --delivery-destination-arn "$delivery_destination_arn"


# DNS alias records.
#
# Z2FDTNDATAQYW2 is the fixed hosted zone ID that alias records use for every CloudFront distribution.
# Ref: https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-properties-route53-recordset-aliastarget.html
aws route53 change-resource-record-sets --hosted-zone-id "$hosted_zone_id" --change-batch "$(
    jq --null-input \
        --arg DOMAIN_NAME "$DOMAIN_NAME" \
        --arg DISTRIBUTION_DOMAIN_NAME "$distribution_domain_name" \
        '{
            "Changes": [
                [$DOMAIN_NAME, "www.\($DOMAIN_NAME)"][] as $name |
                ["A", "AAAA"][] as $type |
                {
                    "Action": "UPSERT",
                    "ResourceRecordSet": {
                        "Name": $name,
                        "Type": $type,
                        "AliasTarget": {
                            "HostedZoneId": "Z2FDTNDATAQYW2",
                            "DNSName": $DISTRIBUTION_DOMAIN_NAME,
                            "EvaluateTargetHealth": false
                        }
                    }
                }
            ]
        }'
)"
```


# Access Logs (CloudWatch Log Analytics)

<https://us-east-1.console.aws.amazon.com/cloudwatch/home?region=us-east-1#log-analytics>

## Request URIs aggregated by client

```
SOURCE logGroups(namePrefix: [], class: "STANDARD") START=-1h END=0s |
fields concat('[', `c-ip`, '] ', `cs(User-Agent)`) as client
| stats count(*) as count_client_request_uri by client, `cs-uri-stem`
| fields concat(`cs-uri-stem`, ': ', toString(count_client_request_uri)) as request_uri_and_count, count_client_request_uri
| stats sum(count_client_request_uri) as count_requests_per_client, values(request_uri_and_count) as request_uris_and_counts by client
| sort count_requests_per_client desc, client asc, request_uris_and_counts
```

## Request clients aggregated by URI

```
SOURCE logGroups(namePrefix: [], class: "STANDARD") START=-24h END=0s |
fields concat('[', `c-ip`, '] ', `cs(User-Agent)`) as client
| stats count(*) as count_client_request_uri by `cs-uri-stem`, client
| fields concat(client, ': ', toString(count_client_request_uri)) as client_and_count, count_client_request_uri
| stats sum(count_client_request_uri) as count_requests_per_uri, values(client_and_count) as clients_and_counts by `cs-uri-stem`
| sort count_requests_per_uri desc, `cs-uri-stem` asc, clients_and_counts
```
