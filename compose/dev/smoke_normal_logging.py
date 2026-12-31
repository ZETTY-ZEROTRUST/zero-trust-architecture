"""Check one ordinary request through the local ZETTY gateway."""

from urllib.request import Request, urlopen


URL = "http://127.0.0.1:8080/api/v1.0/auth/csrf"


def main() -> None:
    request = Request(URL, headers={"Accept": "application/json"})
    with urlopen(request, timeout=10) as response:
        status = response.status
        request_id = response.headers.get("X-Request-ID")
        server = response.headers.get("Server", "")
        response.read()

    if status != 200 or not request_id or not server.startswith("nginx/"):
        raise SystemExit(
            f"normal request check failed: status={status}, "
            f"request_id={request_id}, server={server}"
        )

    print(f"status={status} request_id={request_id}")


if __name__ == "__main__":
    main()
