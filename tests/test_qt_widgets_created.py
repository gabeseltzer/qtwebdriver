#!/usr/bin/env python3
"""
Test QtWebDriver creating the application window itself (wiki "Option 2: WebDriver creates the
application").

Needs the server with the registered test window (tests/qt_widgets_test_server.cpp, see
build_qt6_app_registered.sh and build_qt5_app_registered.sh). The application class TestWindow is not
started by the program: the client makes the server create it with driver.get("qtwidget://TestWindow").
The server URL can be changed with the environment variable WD_URL (default http://localhost:9517).
The window title depends on the Qt version of the server: set WD_TEST_WINDOW_TITLE to
"QtWebDriver Qt 5 Test Application" for the Qt 5 server (default: the Qt 6 title).

Run with pytest or directly: python3 test_qt_widgets_created.py
"""

import contextlib
import os
import re
import sys

from selenium import webdriver
from selenium.common.exceptions import NoSuchElementException, WebDriverException
from selenium.webdriver.chrome.options import Options as ChromeOptions
from selenium.webdriver.common.by import By

WD_URL = os.environ.get("WD_URL", "http://localhost:9517")
WINDOW_TITLE = os.environ.get("WD_TEST_WINDOW_TITLE", "QtWebDriver Qt 6 Test Application")
QT_MAJOR = re.search(r"Qt (\d)", WINDOW_TITLE).group(1)
WINDOW_URL = "qtwidget://TestWindow"


@contextlib.contextmanager
def session(open_window=True):
    """A session; with open_window the server creates the test window first.

    Deleting the session closes the window (no reuseUI), so every test starts with a new window.
    """
    options = ChromeOptions()
    options.set_capability("browserName", "Qt")
    driver = webdriver.Remote(command_executor=WD_URL, options=options)
    try:
        if open_window:
            driver.get(WINDOW_URL)
        yield driver
    finally:
        driver.quit()


def find(driver, name):
    return driver.find_element(By.ID, name)


def click(driver, name):
    find(driver, name).click()


def result(driver):
    return find(driver, "result-text").text


def counter(driver):
    return find(driver, "counter").text


def test_window_is_created_on_request():
    # A new session only has an empty QWidget created by the server
    with session(open_window=False) as driver:
        assert driver.title == ""
        assert driver.current_url == "qtwidget://QWidget"
        assert len(driver.find_elements(By.ID, "btn-hello")) == 0

        driver.get(WINDOW_URL)
        assert driver.title == WINDOW_TITLE
        assert driver.current_url == WINDOW_URL
        assert len(driver.window_handles) == 1
        assert find(driver, "title-label").text == WINDOW_TITLE


def test_unknown_class():
    with session(open_window=False) as driver:
        try:
            driver.get("qtwidget://DoesNotExist")
            assert False, "WebDriverException expected"
        except WebDriverException as e:
            assert "cant load widget" in e.msg
        assert driver.current_url == "qtwidget://QWidget"


def test_simple_buttons():
    with session() as driver:
        click(driver, "btn-hello")
        assert result(driver) == f"Hello from Qt {QT_MAJOR} QtWebDriver!"

        click(driver, "btn-goodbye")
        assert result(driver) == "Goodbye!"

        click(driver, "btn-clear")
        assert result(driver) == "Message cleared"


def test_counter():
    with session() as driver:
        assert counter(driver) == "0"

        for _ in range(3):
            click(driver, "btn-increment")
        assert counter(driver) == "3"
        assert result(driver) == "Counter incremented to 3"

        click(driver, "btn-decrement")
        assert counter(driver) == "2"

        click(driver, "btn-reset")
        assert counter(driver) == "0"
        assert result(driver) == "Counter reset to 0"


def test_text_input():
    with session() as driver:
        text_input = find(driver, "text-input")

        click(driver, "btn-submit")
        assert result(driver) == "No text entered!"

        text_input.send_keys("Hello from Selenium!")
        assert text_input.get_dom_attribute("text") == "Hello from Selenium!"

        click(driver, "btn-submit")
        assert result(driver) == "You submitted: Hello from Selenium!"

        text_input.clear()
        assert text_input.get_dom_attribute("text") == ""


def test_find_elements():
    with session() as driver:
        assert len(driver.find_elements(By.CLASS_NAME, "QPushButton")) == 7
        assert len(driver.find_elements(By.XPATH, "//QPushButton")) == 7
        assert len(driver.find_elements(By.XPATH, "//*")) > 7
        assert find(driver, "btn-hello").get_dom_attribute("objectName") == "btn-hello"
        assert find(driver, "btn-hello").tag_name == "QPushButton"

        try:
            find(driver, "does-not-exist")
            assert False, "NoSuchElementException expected"
        except NoSuchElementException:
            pass


def test_each_session_gets_a_new_window():
    with session() as driver:
        click(driver, "btn-increment")
        assert counter(driver) == "1"

    # The window was closed with the session, the state is gone
    with session() as driver:
        assert counter(driver) == "0"


if __name__ == "__main__":
    failed = 0
    for name, test in sorted(globals().items()):
        if name.startswith("test_") and callable(test):
            try:
                test()
                print(f"PASSED {name}")
            except Exception as e:
                failed += 1
                print(f"FAILED {name}: {type(e).__name__}: {str(e).splitlines()[0] if str(e) else ''}")
    sys.exit(1 if failed else 0)
