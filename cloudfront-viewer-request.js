function handler(event) {
	const request = event.request;
	const uri = request.uri;

	const host = request.headers.host ? request.headers.host.value.toLowerCase() : "";
	if (host === "arnavion.dev" && !uri.startsWith("/.well-known/")) {
		return redirect(`https://www.arnavion.dev${uri}`);
	}
	if (host === "www.arnavion.dev" && uri.startsWith("/.well-known/")) {
		return redirect(`https://arnavion.dev${uri}`);
	}

	if (
		(uri === "/blog" || (uri.startsWith("/blog/") && uri !== "/blog/index.xml")) &&
		!uri.endsWith("/index.html")
	) {
		if (request.uri.endsWith("/")) {
			request.uri = `${uri}index.html`;
		}
		else {
			request.uri = `${uri}/index.html`;
		}
	}

	return request;
}

function redirect(uri) {
	return {
		statusCode: 308,
		statusDescription: "Permanent Redirect",
		headers: {
			"location": { value: uri },
		},
	};
}
