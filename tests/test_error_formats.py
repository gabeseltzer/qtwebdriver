#!/usr/bin/env python3
"""
Test that errors follow the protocol the session was created with:
W3C ({"value": {"error", "message", "stacktrace"}} and the HTTP status of the specification)
for `capabilities` sessions and when no session is found, and the JSON Wire format
({"status", "value": {"message"}}) for `desiredCapabilities` sessions.

Needs a QtWebDriver server with a Qt application on port 9517.
"""

import requests

BASE = "http://localhost:9517"
# Deleting a session closes all application windows unless it was created with reuseUI
CAPS = {"browserName": "Qt"}
W3C_CAPS = {**CAPS, "qtwd:reuseUI": True}
JSON_WIRE_CAPS = {**CAPS, "reuseUI": True}


def _create_session(payload):
    return requests.post(f"{BASE}/session", json=payload).json()


def _find_missing_element(session_id):
    return requests.post(
        f"{BASE}/session/{session_id}/element",
        json={"using": "css selector", "value": "#does-not-exist"})


def test_error_formats():
    """Errors must follow the protocol the session was created with"""
    # W3C session: {"value": {"error", "message", "stacktrace"}} and spec HTTP status
    data = _create_session({"capabilities": {"alwaysMatch": W3C_CAPS}})
    session_id = data["value"]["sessionId"]
    try:
        response = _find_missing_element(session_id)
        body = response.json()
        assert "status" not in body, body
        assert response.status_code == 404, response.status_code
        assert body["value"]["error"] == "no such element", body
        assert "message" in body["value"], body
    finally:
        requests.delete(f"{BASE}/session/{session_id}")

    # No session found: W3C is the default format
    response = requests.get(f"{BASE}/session/does-not-exist/title")
    body = response.json()
    assert response.status_code == 404, response.status_code
    assert body["value"]["error"] == "invalid session id", body
    assert "status" not in body, body

    # JSON Wire session: legacy numeric status
    data = _create_session({"desiredCapabilities": JSON_WIRE_CAPS})
    session_id = data["sessionId"]
    try:
        body = _find_missing_element(session_id).json()
        assert body["status"] == 7, body
        assert "error" not in body["value"], body
    finally:
        requests.delete(f"{BASE}/session/{session_id}")


if __name__ == "__main__":
    test_error_formats()
    print("error format tests passed")
