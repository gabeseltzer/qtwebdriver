#!/usr/bin/env python3
"""
Test QtWebDriver with Qt Quick (QML) UI elements.

Needs the Qt Quick test application (tests/qt_quick_test_app, see build_quick_test_app.sh) with
embedded QtWebDriver. The server URL can be changed with the environment variable WD_URL
(default http://localhost:9517).

Run with pytest or directly: python3 test_qt_quick.py
"""

import contextlib
import os
import sys

from selenium import webdriver
from selenium.common.exceptions import InvalidSelectorException, NoSuchElementException
from selenium.webdriver.chrome.options import Options as ChromeOptions
from selenium.webdriver.common.by import By

WD_URL = os.environ.get("WD_URL", "http://localhost:9517")
WINDOW_TITLE = "QtWebDriver Quick Test Application"


@contextlib.contextmanager
def session():
    """A session attached to the window of the test application.

    reuseUI keeps the window open when the session is deleted, so each test can create its own session.
    """
    options = ChromeOptions()
    options.set_capability("browserName", "Qt")
    options.set_capability("qtwd:browserStartWindow", WINDOW_TITLE)
    options.set_capability("qtwd:reuseUI", True)
    driver = webdriver.Remote(command_executor=WD_URL, options=options)
    try:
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


def test_window():
    with session() as driver:
        assert driver.title == WINDOW_TITLE
        assert len(driver.window_handles) == 1
        assert find(driver, "title-label").text == WINDOW_TITLE


def test_simple_buttons():
    with session() as driver:
        click(driver, "btn-clear")
        assert result(driver) == "Message cleared"

        click(driver, "btn-hello")
        assert result(driver) == "Hello from QtWebDriver!"

        click(driver, "btn-goodbye")
        assert result(driver) == "Goodbye!"

        click(driver, "btn-clear")
        assert result(driver) == "Message cleared"


def test_counter():
    with session() as driver:
        click(driver, "btn-reset")
        assert counter(driver) == "0"
        assert result(driver) == "Counter reset to 0"

        for _ in range(3):
            click(driver, "btn-increment")
        assert counter(driver) == "3"
        assert result(driver) == "Counter incremented to 3"

        click(driver, "btn-decrement")
        assert counter(driver) == "2"
        assert result(driver) == "Counter decremented to 2"

        click(driver, "btn-reset")
        assert counter(driver) == "0"


def test_text_input():
    with session() as driver:
        text_input = find(driver, "text-input")
        text_input.clear()

        click(driver, "btn-submit")
        assert result(driver) == "No text entered!"

        text_input.send_keys("Hello from Selenium!")
        assert text_input.text == "Hello from Selenium!"

        click(driver, "btn-submit")
        assert result(driver) == "You submitted: Hello from Selenium!"

        text_input.clear()
        assert text_input.text == ""


def test_element_properties():
    with session() as driver:
        button = find(driver, "btn-hello")
        assert button.text == "Say Hello"
        assert button.tag_name == "TestButton"
        assert button.get_dom_attribute("objectName") == "btn-hello"
        assert button.size == {"width": 160, "height": 36}


def test_find_elements():
    with session() as driver:
        # By.ID matches objectName, By.CLASS_NAME and By.TAG_NAME the QML type name
        assert len(driver.find_elements(By.CLASS_NAME, "TestButton")) == 7
        assert len(driver.find_elements(By.TAG_NAME, "TestButton")) == 7
        assert len(driver.find_elements(By.ID, "btn-hello")) == 1

        # All elements and elements by type or objectName with XPath
        assert len(driver.find_elements(By.XPATH, "//*")) > 7
        assert len(driver.find_elements(By.XPATH, "//TestButton")) == 7
        assert len(driver.find_elements(By.XPATH, "//TestGroupBox")) == 4
        assert len(driver.find_elements(By.XPATH, "//*[@objectName='btn-hello']")) == 1

        # Elements below an element
        group = driver.find_elements(By.XPATH, "//TestGroupBox")[0]
        assert len(group.find_elements(By.CLASS_NAME, "TestButton")) == 3


def test_find_errors():
    with session() as driver:
        try:
            find(driver, "does-not-exist")
            assert False, "NoSuchElementException expected"
        except NoSuchElementException:
            pass

        # By.NAME (the name is the window title in the widgets extension and not supported for QML),
        # other CSS than id and class, and link text cannot be resolved
        for by, value in ((By.NAME, "btn-hello"), (By.CSS_SELECTOR, "div > p"), (By.LINK_TEXT, "Say Hello")):
            try:
                driver.find_element(by, value)
                assert False, f"InvalidSelectorException expected for {by} {value}"
            except InvalidSelectorException:
                pass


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
