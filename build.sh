#!/bin/bash

set -euo pipefail

openpgpkey_hash() {
	key_id="$1"

	gpg-wks-client --print-wkd-hash "$(
		gpg --list-keys --with-colons "$key_id" |
			awk -F: '/^uid:/ { print($10) }'
	)" |
		cut '-d ' -f1
}

well_known_openpgpkey() {
	key_id="$1"

	key_hash="$(openpgpkey_hash "$key_id")"

	mkdir -p 'out/.well-known/openpgpkey/hu'
	gpg --export "$key_id" >"out/.well-known/openpgpkey/hu/$key_hash"
}

blog_out_dirname() {
	out="$1"
	out="${out#src/blog/}"
	out="${out%.md}"
	printf '%s' "$out"
}

blog_title() (
	trap 'rm -f title.html' EXIT
	printf '$title$' > title.html
	pandoc \
		--fail-if-warnings \
		--output - --to html5 --template title.html \
		--from markdown-smart "$1"
)

blog_pubdate() (
	trap 'rm -f pubdate.html' EXIT
	printf '$date$' > pubdate.html
	date="$(
		pandoc \
			--fail-if-warnings \
			--output - --to html5 --template pubdate.html \
			--from markdown-smart "$1"
	)"
	date --date "$date" --iso-8601=seconds --utc
)

rm -rf out
mkdir -p out


cp -R src/.well-known out/


# /.well-known/openpgpkey/
well_known_openpgpkey 'C234FF14FC3895C194A705AE89A451A9C0E3AF0B'
well_known_openpgpkey '4FD3B6598098B909B9B577A068CBF71768A68A0A'


# CSS
css="$(sassc --style compressed src/style.scss)"


# /index.html
pandoc \
	--fail-if-warnings \
	--output out/index.html --to html5 --template templates/index.html \
	--variable "css:$css" \
	--filter pandoc-filter \
	--from markdown-smart \
	src/index.md


# /blog/*/index.html
pgp_key_id='4FD3B6598098B909B9B577A068CBF71768A68A0A'
pgp_key_hash="$(openpgpkey_hash "$pgp_key_id")"

previous=''
current=''
for next in src/blog/* ''; do
	if [ "$next" == 'src/blog/index.md' ]; then
		continue
	fi

	if [ -n "$current" ]; then
		previous_out=''
		previous_title=''
		if [ -n "$previous" ]; then
			previous_out="$(blog_out_dirname "$previous")"
			previous_title="$(blog_title "$previous")"
		fi

		current_out="$(blog_out_dirname "$current")"

		next_out=''
		next_title=''
		if [ -n "$next" ]; then
			next_out="$(blog_out_dirname "$next")"
			next_title="$(blog_title "$next")"
		fi

		mkdir -p "out/blog/$current_out"
		pandoc \
			--fail-if-warnings \
			--output "out/blog/$current_out/index.html" --to html5 --template templates/blog/post.html \
			--variable "css:$css" \
			--variable "blog_previous_filename:$previous_out" \
			--variable "blog_previous_title:$previous_title" \
			--variable "blog_current_dirname:$current_out" \
			--variable "blog_next_filename:$next_out" \
			--variable "blog_next_title:$next_title" \
			--variable "pgp_key_id:$pgp_key_id" \
			--variable "pgp_key_hash:$pgp_key_hash" \
			--filter pandoc-filter \
			--from markdown-smart \
			"$current"
	fi

	previous="$current"
	current="$next"
done


# /blog/index.html

blog_index_content=''

for current in src/blog/*; do
	if [ "$current" == 'src/blog/index.md' ]; then
		continue
	fi

	current_out="$(blog_out_dirname "$current")"
	current_title="$(blog_title "$current")"

	blog_index_content="$(printf -- '- [%s](%s)\n%s' "$current_title" "/blog/$current_out/" "$blog_index_content")"
done

pandoc \
	--fail-if-warnings \
	--output out/blog/index.html --to html5 --template templates/blog/index.html \
	--variable "css:$css" \
	--from markdown-smart src/blog/index.md <(printf '%s' "$blog_index_content")


# /blog/index.xml

blog_feed_entries=''

for current in src/blog/*; do
	if [ "$current" == 'src/blog/index.md' ]; then
		continue
	fi

	current_out="$(blog_out_dirname "$current")"
	current_title="$(blog_title "$current")"

	blog_feed_entries="$(
		pandoc \
			--fail-if-warnings \
			--output - --template templates/blog/post.xml \
			--variable "blog_current_dirname:$current_out" \
			--variable "blog_current_pubdate:$(blog_pubdate "$current")" \
			--from markdown-smart "$current"
	)$blog_feed_entries"
done

printf "<?xml version=\"1.0\" encoding=\"utf-8\" standalone=\"yes\"?>
<feed xmlns=\"http://www.w3.org/2005/Atom\">
	<id>https://www.arnavion.dev/blog/</id>
	<title>Blog - www.arnavion.dev</title>
	<updated>$(date --iso-8601=seconds --utc)</updated>
	<link href=\"https://www.arnavion.dev/blog/\" />
	<link href=\"https://www.arnavion.dev/blog/index.xml\" rel=\"self\" />
%s
</feed>
" "$blog_feed_entries" > out/blog/index.xml

echo 'OK'


if [ "${1:-}" = 'publish' ]; then
	AWS_WWW_NAME='www-arnavion-dev'
	AWS_WWW_BUCKET_NAME='www-arnavion-dev'
	AWS_WWW_HOSTNAME='www.arnavion.dev'

	distribution_id="$(
		aws cloudfront list-distributions \
			--query "DistributionList.Items[?Aliases.Items && contains(Aliases.Items, '$AWS_WWW_HOSTNAME')].Id | [0]" --output text
	)"

	response_headers_policy_id="$(
		aws cloudfront list-response-headers-policies \
			--type custom \
			--query "ResponseHeadersPolicyList.Items[?ResponseHeadersPolicy.ResponseHeadersPolicyConfig.Name == '$AWS_WWW_NAME'].ResponseHeadersPolicy.Id | [0]" --output text
	)"

	# Strip trailing newline to match the HTML output
	css_sha256="$(<<< "$css" head -c -1 | openssl dgst -binary -sha256 | base64 -w 0)"

	# Update the CloudFront functions
	for event_type in 'viewer-request' 'viewer-response'; do
		function_etag="$(
			aws cloudfront update-function \
				--name "$AWS_WWW_NAME-$event_type" \
				--if-match "$(aws cloudfront describe-function --name "$AWS_WWW_NAME-$event_type" --query ETag --output text)" \
				--function-config 'Comment=,Runtime=cloudfront-js-2.0' \
				--function-code "fileb://$PWD/cloudfront-$event_type.js" \
				--query ETag --output text
		)"
		aws cloudfront publish-function \
			--name "$AWS_WWW_NAME-$event_type" \
			--if-match "$function_etag" >/dev/null
	done

	# Update the CSP in the response headers policy
	response_headers_policy_config="$(
		aws cloudfront get-response-headers-policy-config \
			--id "$response_headers_policy_id" \
			--query ResponseHeadersPolicyConfig --output json |
			jq \
				--compact-output \
				--arg CSP "default-src 'none'; media-src 'self'; style-src 'sha256-$css_sha256'" \
				'
					.SecurityHeadersConfig |= with_entries(select(.value != {})) |
					.SecurityHeadersConfig.ContentSecurityPolicy.ContentSecurityPolicy = $CSP
				'
	)"
	aws cloudfront update-response-headers-policy \
		--id "$response_headers_policy_id" \
		--if-match "$(aws cloudfront get-response-headers-policy-config --id "$response_headers_policy_id" --query ETag --output text)" \
		--response-headers-policy-config "$response_headers_policy_config" >/dev/null

	aws s3 sync "$PWD/out" "s3://$AWS_WWW_BUCKET_NAME" \
		--delete \
		--exclude '*' \
		--include 'index.html' \
		--include 'blog/*' --exclude 'blog/index.xml'
	aws s3 cp "$PWD/out/blog/index.xml" "s3://$AWS_WWW_BUCKET_NAME/blog/index.xml" --content-type 'application/xml'
	aws s3 sync "$PWD/out/.well-known/matrix" "s3://$AWS_WWW_BUCKET_NAME/.well-known/matrix" --delete --content-type 'application/json'
	aws s3 sync "$PWD/out/.well-known/openpgpkey" "s3://$AWS_WWW_BUCKET_NAME/.well-known/openpgpkey" --delete --content-type 'application/octet-stream'

	aws cloudfront create-invalidation --distribution-id "$distribution_id" --paths '/*' >/dev/null
fi
