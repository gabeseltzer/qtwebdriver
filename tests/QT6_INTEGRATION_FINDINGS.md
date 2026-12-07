# Embedding QtWebDriver into a Qt 6 application

QtWebDriver can be embedded into a Qt 6 application (single process, no separate WebDriver
executable). This document describes how to do it and what to watch out for.

Verified with Qt 6.8.8 and 6.12.0, g++ 15.2 and the CMake build of this repository: the complete
build (core, widgets extension `WebDriver_extension_qt_base`, Quick extension
`WebDriver_extension_qt_quick`, tests) compiles without changes, and the widgets test application
runs. Qt 6.12.0 was used for the functional tests with Selenium.

## 1. Build the QtWebDriver libraries

```bash
cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=/opt/Qt/6.12.0/gcc_64
cmake --build out/cmake -j
```

The static libraries end up in `out/cmake/libs`: `libWebDriver_core.a`,
`libWebDriver_extension_qt_base.a` (and `..._quick.a`), `libchromium_base.a`.
Applications that use CMake simply link `QtWebDriver::QtWebDriver` (see the top-level `Readme.md`),
which provides include paths, definitions and the C++17 requirement.

## 2. Compile and link your own application without CMake

`tests/build_qt6_app_embedded.sh` shows a plain `g++` command line.
What matters:

| Setting | Reason |
|---|---|
| Include path: `<repo>/inc` and `<repo>/src/webdriver` only | QtWebDriver headers include each other as `"base/..."`, `"commands/..."`, `"extension_qt/..."`. |
| **Never** add `<repo>/inc/base` (or other subdirectories of `inc`) | `inc/base/time.h` would shadow the system `<time.h>`. `<ctime>`, which Qt 6's `<chrono>` includes, then fails with `'clock' has not been declared in '::'` (and the same for `mktime`, `time`, ...). The order of includes does not matter, only the include path. |
| `-std=gnu++17` | Qt 6 needs C++17 (older standards fail in `qcompilerdetection.h`). The Chromium base code uses `typeof` (`inc/base/eintr_wrapper.h`), which exists only with GNU extensions, see section 6. |
| `-DOS_POSIX -DQT_NO_OPENGL -D__STDC_FORMAT_MACROS` | The definitions the CMake targets export to their consumers (`OS_WIN` and others on other platforms). `OS_POSIX` selects the command line handling, so it must match the libraries. |
| Link: `libWebDriver_core.a`, `libWebDriver_extension_qt_base.a`, `libchromium_base.a`, `Qt6Core Qt6Gui Qt6Widgets Qt6Network`, `pthread`, `dl` | Add `libWebDriver_extension_qt_quick.a` and `Qt6Qml Qt6Quick Qt6Test` when using the Quick extension. |

No other flags are needed (in particular `-fpermissive`, `-D_GLIBCXX_USE_C99_STDINT_TR1`).

The Qt 6 specific code of QtWebDriver (`qsizetype` handling, the QML/Quick metatype code) is part
of the libraries and builds without changes.

## 3. Start the server from `main()`

Create the `QApplication` first, register the view extensions, then configure and start the server.
Three headers do this, pick one:

| Header | Use |
|---|---|
| `tests/Headers_Qt6_Minimal.h` | `wd_setup(argc, argv)` for widgets applications. Uses `webdriver::RegisterWidgetExtension()` from the libraries. Shortest variant. |
| `tests/wd_core_only.h` | `wd_helpers::setup(argc, argv)`. Same for widgets, but registers everything manually. Used by the test applications. |
| `src/Test/Headers.h` | `wd_setup()` with Quick and the other extensions, as used by the QtWebDriver tests. |

```cpp
int main(int argc, char *argv[]) {
    base::AtExitManager exit;
    QApplication app(argc, argv);
    app.setQuitOnLastWindowClosed(false);
    wd_helpers::setup(argc, argv);     // starts the server, default port 9517
    MainWindow window;
    window.show();
    return app.exec();
}
```

The server accepts the usual switches, e.g. `--port=9517 --verbose`.

## 4. Test application

`tests/qt_widgets_test_app.cpp` is a widgets application with buttons, a counter and a text field; every
widget has an `objectName`. It builds with Qt 5 (`tests/build_qt5_app_embedded.sh`) and Qt 6
(`tests/build_qt6_app_embedded.sh`). The window class is `tests/qt_widgets_test_window.h`, also used by
the registered server below; the window title is `QtWebDriver Qt <5|6> Test Application`.

```bash
export PATH=/opt/Qt/6.12.0/gcc_64/bin:$PATH      # qmake6 is used to find Qt
tests/build_qt6_app_embedded.sh          # libraries from out/cmake/libs
QT_QPA_PLATFORM=offscreen out/qt6_widgets_test_app_embedded/qt6_widgets_test_app_embedded --port=9517   # without display
```

`WD_BUILD` is the library directory (default `out/cmake/libs`, as built above), `OUT_DIR` the output
directory (default `out/qt6_widgets_test_app_embedded`) and `QT_PATH` the Qt 6 installation prefix (default:
`qmake6` from PATH).
The script and `tests/build_qt5_app_embedded.sh` show a plain `g++` command line.

`tests/qt_quick_test_app/` is the same application in QML for Qt 5 and Qt 6, built with
`tests/build_quick_test_app.sh` (needs libraries with the Quick extension) and tested with
`tests/test_qt_quick.py`: window, clicks, counter, text input and lookups by `objectName` (`#id`),
QML type name and XPath work with Qt 5.15.19 and 6.12.0.

Verified with Selenium 4.54:

- Session creation, window handles, timeouts, `/status`.
- Clicking buttons and reading labels of the application window.
- Errors arrive as W3C errors (`NoSuchElementException`, `invalid session id`, ...).

Things to know when writing a client for the widgets extension:

- A new session creates an empty `QWidget`. To control the application's own window, request it by
  title with the capability `qtwd:browserStartWindow` (`"*"` takes the first window). Only one
  session can exist at a time; `qtwd:reuseUI: true` replaces an existing one.
- Locators, see section 4.1.

### 4.1 Finding elements

The W3C specification only knows the strategies `css selector`, `link text`, `partial link text`,
`tag name` and `xpath`. Selenium 4 clients therefore turn `By.id`, `By.name` and `By.className` into CSS
selectors, and Selenium 3 / JSON Wire clients send the strategies `id`, `name` and `class name`. The widget
and QML views have no DOM, so `find_element_commands.cc` converts exactly these generated selectors back:

| Lookup | Python (Selenium 4.54) | Java (trunk) | C# (trunk) | JSON Wire (Selenium 3) |
|---|---|---|---|---|
| `By.id("btn-hello")` | `[id="btn-hello"]` | `#btn\-hello` | `#btn\-hello` | `id` / `btn-hello` |
| `By.name("x")` | `[name="x"]` | `*[name='x']` | `*[name ="x"]` | `name` / `x` |
| `By.className("Foo")` | `.Foo` | `.Foo` | `.Foo` | `class name` / `Foo` |

Python does not escape the value. Java and C# escape special characters including `-` (`btn\-hello`) and
write a leading digit as a hex escape (`\31 a`); the server removes these escapes. Also accepted: single or
double quotes, an unquoted value, spaces inside the brackets, and `*` in front. (Java and C# columns are
taken from the sources on GitHub, `W3CHttpCommandCodec`/`Css.java` and `By.cs`; older releases may differ.)

How the views resolve the converted locators:

| Locator | Widgets (`QWidget`) | QML / Quick items |
|---|---|---|
| `id` (`By.id`, `#x`, `[id=x]`) | `objectName` | `objectName` |
| `class name` (`By.className`, `.x`) | exact Qt class name, e.g. `QPushButton` | exact class name |
| `name` (`By.name`, `[name=x]`) | `windowTitle()` of the child widgets | not supported |
| `tag name` | not supported | class name |
| `xpath` | supported | supported |
| other CSS, `link text`, `partial link text` | not supported | not supported |

Unsupported locators and selectors fail with `invalid selector` (HTTP 400, JSON Wire status 32). An
element that does not exist fails with `no such element` (HTTP 404, status 7).

## 5. Choosing an approach

- **Embedded** (this document): one process, direct access to the application's widgets and QML items.
  Works with Qt 6.
- **Class registration** (wiki, "Option 2: WebDriver creates the application"): the WebDriver server
  creates your widget class itself (`driver.get("qtwidget://MyWidget")`), so the application code is not
  modified, but the class must be registered in a WebDriver build
  (`ViewCreator::RegisterViewClass<T>()`, see `src/Test/main.cc`). `tests/qt_widgets_test_server.cpp`
  does this in a few lines with the registration functions of the libraries: it registers `TestWindow`
  (`tests/qt_widgets_test_window.h`, the window of the widgets test application) and starts the server,
  but does not open any window. Build it with `tests/build_qt6_app_registered.sh` (Qt 5: `build_qt5_app_registered.sh`); a session then
  starts with an empty `QWidget`, and `driver.get("qtwidget://TestWindow")` makes the server create the
  window (title, clicks, counter, text input and lookups work, `tests/test_qt_widgets_created.py`).
  Verified with Qt 6.12.0 and Qt 5.15.19. Deleting the session closes the window; an unknown class name fails with
  "cant load widget".

## 6. Qt 6 porting status

| Topic | Status |
|---|---|
| C++ standard | CMake and gyp builds use `gnu++17`. Qt 6 requires at least C++17. |
| `typeof` | Used only in the `HANDLE_EINTR` macro (`inc/base/eintr_wrapper.h`), which `logging.cc`, `file_util_posix.cc`, `platform_file_posix.cc`, `debugger_posix.cc` and `file_stream_posix.cc` use. Fine with `gnu++17`; with strict `-std=c++17` those files fail (`'typeof' was not declared`). Either use `gnu++17` or add `-Dtypeof=__typeof__`. |
| `qsizetype` / template deduction (`qMax(int, qsizetype)` in Qt headers) | Qt 6 uses 64-bit `qsizetype` where Qt 5 used `int`. The Qt specific code (`src/webdriver/extension_qt`) has `QT_VERSION >= 6` branches and compiles with Qt 6.8.8 and 6.12.0 without errors or `-fpermissive`. The error seen with Qt 6.8.2 could not be reproduced. |
| QML/Quick metatypes (`QMetaTypeInterfaceWrapper<QJSValue>`, `QQmlListReference`) | The Quick extension uses the Qt 6 `QMetaType` API (e.g. `qml_view_util.cc`) and builds with Qt 6.8.8 and 6.12.0. A translation unit that includes the complete `src/Test/Headers.h` with Quick enabled compiles without errors. The Quick extension runs with Qt 5.15.19 and 6.12.0: `tests/test_qt_quick.py` drives a QML application (clicks, text input, lookups). |
| QtWebKit | Does not exist in Qt 6, keep `WD_CONFIG_WEBKIT` off. |

## 7. Possible follow-ups

- Replace `typeof` by `__typeof__` in `inc/base/eintr_wrapper.h`; applications could then use strict
  `-std=c++17`.
- Longer term: the dependency on the Chromium base copy could be reduced by using Qt classes where possible.
