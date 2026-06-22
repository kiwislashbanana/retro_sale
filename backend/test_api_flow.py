import json
import subprocess
import sys
import time
from urllib.error import HTTPError
from urllib.request import Request, urlopen
from uuid import uuid4


BASE_URL = "http://127.0.0.1:8011"


def request(
    method: str,
    path: str,
    payload: dict | None = None,
    token: str | None = None,
):
    body = None if payload is None else json.dumps(payload).encode("utf-8")
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = f"Bearer {token}"
    req = Request(
        f"{BASE_URL}{path}",
        data=body,
        method=method,
        headers=headers,
    )
    try:
        with urlopen(req, timeout=8) as response:
            return response.status, json.loads(response.read().decode("utf-8"))
    except HTTPError as error:
        return error.code, json.loads(error.read().decode("utf-8"))


def wait_until_ready() -> None:
    for _ in range(30):
        try:
            status, _ = request("GET", "/health")
            if status == 200:
                return
        except OSError:
            pass
        time.sleep(0.5)
    raise RuntimeError("API did not start on port 8011")


def run_flow() -> None:
    email = f"defense-{uuid4().hex[:8]}@retro.test"
    password = "Defense123!"

    status, registration = request(
        "POST",
        "/register",
        {"email": email, "password": password},
    )
    assert status == 200 and registration["requires_verification"]

    status, verified = request(
        "POST",
        "/register/verify",
        {"email": email, "code": registration["dev_code"]},
    )
    assert status == 200 and verified["access_token"]

    status, login = request("POST", "/login", {"email": email, "password": password})
    assert status == 200
    user_id = login["user"]["id"]
    token = login["access_token"]

    status, _ = request(
        "POST",
        f"/users/{user_id}/push-token",
        {"token": "test_" + "x" * 160, "platform": "android"},
        token,
    )
    assert status == 200

    status, products = request("GET", "/products")
    assert status == 200 and products
    product = products[0]

    status, _ = request(
        "POST",
        f"/favorites/{user_id}/items",
        {"product_id": product["id"]},
        token,
    )
    assert status == 200

    status, cart = request(
        "POST",
        f"/cart/{user_id}/items",
        {"product_id": product["id"], "quantity": 2},
        token,
    )
    assert status == 200 and cart["total"] == product["price"] * 2

    status, alert = request(
        "POST",
        f"/alerts/{user_id}",
        {"product_id": product["id"], "target_price": product["price"]},
        token,
    )
    assert status == 201 and alert["triggered"]

    status, alert = request(
        "PATCH",
        f"/alerts/{user_id}/{product['id']}",
        {"enabled": False},
        token,
    )
    assert status == 200 and not alert["enabled"]

    status, order = request("POST", f"/orders/{user_id}", {}, token)
    assert status == 201 and order["total"] == product["price"] * 2

    status, empty_cart = request("GET", f"/cart/{user_id}", token=token)
    assert status == 200 and empty_cart["items"] == []

    status, orders = request("GET", f"/orders/{user_id}", token=token)
    assert status == 200 and len(orders) == 1

    status, _ = request("DELETE", f"/favorites/{user_id}/items/{product['id']}", token=token)
    assert status == 200

    status, favorites = request("GET", f"/favorites/{user_id}", token=token)
    assert status == 200 and favorites["items"] == []

    status, _ = request("DELETE", f"/alerts/{user_id}/{product['id']}", token=token)
    assert status == 200


def main() -> None:
    server = subprocess.Popen(
        [
            sys.executable,
            "-m",
            "uvicorn",
            "main:app",
            "--host",
            "127.0.0.1",
            "--port",
            "8011",
        ],
    )
    try:
        wait_until_ready()
        run_flow()
        print("API smoke flow passed: auth, catalog, favorites, cart, alerts, checkout, orders.")
    finally:
        server.terminate()
        server.wait(timeout=10)


if __name__ == "__main__":
    main()
