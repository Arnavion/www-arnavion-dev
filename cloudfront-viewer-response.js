function handler(event) {
	const response = event.response;

	if (event.request.uri === "/blog/index.xml") {
		response.headers["content-type"] = { value: "application/atom+xml" };
	}

	return response;
}
