#!/usr/bin/env python3
"""
Test W3C WebDriver endpoints with QtWebDriver
"""

import logging
import requests
from selenium import webdriver
from selenium.webdriver.chrome.options import Options as ChromeOptions

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s"
)
logger = logging.getLogger(__name__)

def test_w3c_endpoints():
    """Test W3C WebDriver protocol endpoints"""
    logger.info("W3C WebDriver Endpoint Test")
    logger.info("=" * 80)
    
    # Configure for QtWebDriver
    options = ChromeOptions()
    options.set_capability("browserName", "Qt")
    
    driver = None
    try:
        # Connect to QtWebDriver
        logger.info("Connecting to QtWebDriver at http://localhost:9517")
        driver = webdriver.Remote(
            command_executor="http://localhost:9517",
            options=options
        )
        logger.info(f"✓ Session created: {driver.session_id}")
        
        # Test 1: Window handles (already tested, but let's verify)
        logger.info("\nTest 1: GET /session/{id}/window/handles")
        windows = driver.window_handles
        logger.info(f"✓ Window handles: {windows}")
        
        # Test 2: Current window handle
        logger.info("\nTest 2: GET /session/{id}/window")
        current = driver.current_window_handle
        logger.info(f"✓ Current window: {current}")
        
        # Test 3: Execute script (W3C: /session/{id}/execute/sync)
        logger.info("\nTest 3: POST /session/{id}/execute/sync")
        try:
            result = driver.execute_script("return 2 + 2;")
            logger.info(f"✓ Execute script result: {result}")
        except Exception as e:
            logger.warning(f"⚠ Execute script failed: {e}")
        
        # Test 3.5: Set timeouts (W3C format)
        logger.info("\nTest 3.5: POST /session/{id}/timeouts (W3C format)")
        try:
            driver.set_script_timeout(10)
            driver.implicitly_wait(1)
            driver.set_page_load_timeout(30)
            logger.info(f"✓ Timeouts set successfully (W3C format)")
        except Exception as e:
            logger.warning(f"⚠ Set timeouts failed: {e}")
        
        # Test 4: Execute async script (W3C: /session/{id}/execute/async)
        logger.info("\nTest 4: POST /session/{id}/execute/async")
        try:
            driver.set_script_timeout(5)
            result = driver.execute_async_script("arguments[arguments.length - 1](42);")
            logger.info(f"✓ Execute async script result: {result}")
        except Exception as e:
            # Expected to fail without a real view that supports JavaScript
            logger.info(f"⚠ Execute async script failed (expected without JS view): {type(e).__name__}")
        
        # Test 5: Get title
        logger.info("\nTest 5: GET /session/{id}/title")
        try:
            title = driver.title
            logger.info(f"✓ Title: '{title}'")
        except Exception as e:
            logger.warning(f"⚠ Get title failed: {e}")
        
        # Test 6: Maximize window (W3C: /session/{id}/window/maximize)
        logger.info("\nTest 6: POST /session/{id}/window/maximize")
        try:
            driver.maximize_window()
            logger.info(f"✓ Window maximized")
        except Exception as e:
            # Expected to fail without a real view executor
            logger.info(f"⚠ Maximize window failed (expected without real view): {type(e).__name__}")
        
        logger.info("\n" + "=" * 80)
        logger.info("W3C endpoint tests completed!")
        
    except Exception as e:
        logger.error(f"Test failed: {e}")
        import traceback
        traceback.print_exc()
    finally:
        if driver:
            logger.info("Closing WebDriver session")
            driver.quit()

def _create_session(payload):
    response = requests.post("http://localhost:9517/session", json=payload)
    return response.json()


def test_error_formats():
    """Errors must follow the protocol the session was created with"""
    base = "http://localhost:9517"
    caps = {"browserName": "Qt"}

    # W3C session: {"value": {"error", "message", "stacktrace"}} and spec HTTP status
    data = _create_session({"capabilities": {"alwaysMatch": caps}})
    session_id = data["value"]["sessionId"]
    try:
        response = requests.post(
            f"{base}/session/{session_id}/element",
            json={"using": "css selector", "value": "#does-not-exist"})
        body = response.json()
        assert "status" not in body, body
        assert response.status_code == 404, response.status_code
        assert body["value"]["error"] == "no such element", body
        assert "message" in body["value"], body
    finally:
        requests.delete(f"{base}/session/{session_id}")

    # No session found: W3C is the default format
    response = requests.get(f"{base}/session/does-not-exist/title")
    body = response.json()
    assert response.status_code == 404, response.status_code
    assert body["value"]["error"] == "invalid session id", body
    assert "status" not in body, body

    # JSON Wire session: legacy numeric status
    data = _create_session({"desiredCapabilities": caps})
    session_id = data["sessionId"]
    try:
        response = requests.post(
            f"{base}/session/{session_id}/element",
            json={"using": "css selector", "value": "#does-not-exist"})
        body = response.json()
        assert body["status"] == 7, body
        assert "error" not in body["value"], body
    finally:
        requests.delete(f"{base}/session/{session_id}")


def test_locators():
    """Locators as generated by the Python, Java and C# clients (needs the test_qt_app window)"""
    base = "http://localhost:9517"
    data = _create_session({"capabilities": {"alwaysMatch": {
        "browserName": "Qt",
        "qtwd:reuseUI": True,
        "qtwd:browserStartWindow": "QtWebDriver Test Application"}}})
    session_id = data["value"]["sessionId"]

    def find(using, value):
        response = requests.post(f"{base}/session/{session_id}/element",
                                 json={"using": using, "value": value})
        return response.status_code, response.json()["value"]

    try:
        found = [
            ("css selector", '[id="btn-hello"]'),        # Python By.ID
            ("css selector", "[id='btn-hello']"),
            ("css selector", r"#btn\-hello"),             # Java and C# By.Id (escaped '-')
            ("css selector", "#btn-hello"),
            ("css selector", r"#btn\2d hello"),           # hex escape
            ("id", "btn-hello"),                           # JSON Wire
            ("css selector", ".QPushButton"),              # By.ClassName
            ("class name", "QPushButton"),
            ("xpath", "//*"),
        ]
        for using, value in found:
            status, body = find(using, value)
            assert status == 200, (using, value, status, body)

        # By.Name: Python, Java, C# and JSON Wire send the same lookup
        names = [
            ("css selector", '[name="x"]'),
            ("css selector", "*[name='x']"),
            ("css selector", '*[name ="x"]'),
            ("name", "x"),
        ]
        for using, value in names:
            status, body = find(using, value)
            assert (status, body["error"]) == (404, "no such element"), (using, value, status, body)

        # Selectors the widget views cannot resolve
        for using, value in [("css selector", "div > p"), ("css selector", '[class="x"]'),
                             ("css selector", "#"), ("tag name", "QPushButton"),
                             ("link text", "x")]:
            status, body = find(using, value)
            assert (status, body["error"]) == (400, "invalid selector"), (using, value, status, body)
    finally:
        requests.delete(f"{base}/session/{session_id}")


if __name__ == "__main__":
    test_w3c_endpoints()
    test_error_formats()
    test_locators()
