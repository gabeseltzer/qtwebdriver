# Synopsis
QtWebDriver is a WebDriver implementation for Qt.

It can be used to perform automated Selenium testing of applications based on:
* QtWebkit (Qt 4/5)
* QWidgets (Qt 4/5/6)
* QQuick1 (Qt 4) or QQuick2 (Qt 5/6)  

**Qt 6 Support**: QtWebDriver now supports Qt 6! See [QT6_SUPPORT.md](QT6_SUPPORT.md) for details on building and using QtWebDriver with Qt 6.

If you hadn't used Selenium for automated testing, you may also find this links helpful:
* https://github.com/seleniumhq/selenium
* http://docs.seleniumhq.org/  

# Build and run
QtWebDriver can be built with CMake or with the legacy gyp build (`build.sh`, kept for compatibility).

## CMake
Requires CMake >= 3.16, Python 3 and Qt 4.8, 5 or 6.
```bash
cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=/path/to/Qt/6.x/gcc_64   # e.g. /opt/Qt/6.8.8/gcc_64
cmake --build out/cmake -j
cmake --install out/cmake --prefix out/dist                          # optional
```
Libraries are written to `out/cmake/libs`, executables (`WebDriver_noWebkit`, ...) to `out/cmake/bin`.
Target and library names are the same as in the gyp build (see the header of [CMakeLists.txt](CMakeLists.txt)).

Options (the CMake equivalents of the `wd.gypi` variables):

| Option | Default | Description |
| --- | --- | --- |
| `WD_QT_VERSION` | autodetect | Qt major version: `4`, `5` or `6` (autodetect tries 6, 5, then 4) |
| `WD_CONFIG_QWIDGET_BASE` | `ON` | QWidget extension (also built whenever the Quick/WebKit extensions or tests are enabled) |
| `WD_CONFIG_WEBKIT` | `OFF` | QtWebKit extension and `WebDriver` executable (Qt 4 / Qt 5 < 5.6 only) |
| `WD_CONFIG_QUICK` | `ON` | QML/Quick extension |
| `WD_CONFIG_PLAYER` | `OFF` | Video player support (`WD_ENABLE_PLAYER`) |
| `WD_CONFIG_ONE_KEYRELEASE` | `OFF` | `WD_ENABLE_ONE_KEYRELEASE` |
| `WD_BUILD_MONGOOSE` | `ON` | Compile mongoose into `WebDriver_core` instead of into each executable |
| `WD_BUILD_SHARED_LIBS` | `ON` on Linux (standalone) | Also build shared variants of the libraries and `WebDriver_noWebkit_sharedLibs` |
| `WD_BUILD_TESTS` | `ON` (standalone) | Build the test executables (`src/Test`) |
| `WD_INSTALL` | `ON` (standalone) | Generate the install rules and the `QtWebDriver` package config files |

"Standalone" means QtWebDriver is the top-level project; when it is used as a sub-project the three options above default to `OFF`.

Use `CMAKE_BUILD_TYPE` (`Release` by default, `Debug`, `RelWithDebInfo`) instead of the gyp `mode` variable.

### Using QtWebDriver from another CMake project
QtWebDriver can be used as a sub-project of a superbuild, or from an installed package. Both provide the same
`QtWebDriver::` targets:

```cmake
# Option 1: as a sub-project (add_subdirectory or FetchContent)
add_subdirectory(qtwebdriver)

# Option 2: installed package (cmake --install ... --prefix <prefix>, then -DCMAKE_PREFIX_PATH=<prefix>)
find_package(QtWebDriver 1 REQUIRED COMPONENTS Core Widgets Quick)

target_link_libraries(my_app PRIVATE QtWebDriver::QtWebDriver)   # or QtWebDriver::QtWebDriver_shared
```

* `QtWebDriver::QtWebDriver` links the core and every extension enabled at build time
  (`QtWebDriver::QtWebDriver_shared` does the same with the shared libraries, if they were built).
* The individual libraries are available as `QtWebDriver::chromium_base`, `QtWebDriver::WebDriver_core`,
  `QtWebDriver::WebDriver_extension_qt_base`, `..._quick`, `..._web` (and `*_shared`).
* Components for `find_package`: `Core`, `Widgets` (QWidget extension), `Quick`, `WebKit`. The package also finds
  the Qt installation it was built against, so make sure that Qt is discoverable (e.g. via `CMAKE_PREFIX_PATH`).
* Headers are installed in `<prefix>/include/qtwebdriver`; the required compile definitions are part of the targets.

Registering the Qt view extensions in your `main()` takes a few calls (see `src/Test/main.cc` for a complete example):

```cpp
#include "extension_qt/quick2_extension.h"   // WebDriver_extension_qt_quick (Qt 5/6)
#include "extension_qt/q_extension_setup.h"  // WebDriver_extension_qt_base (QWidget)

QApplication app(argc, argv);
webdriver::RegisterQuick2Extension();   // optional
// The widget extension is registered last: other views (e.g. QWebView) are QWidgets as well.
webdriver::QWidgetViewCreator* widgets = webdriver::RegisterWidgetExtension();
widgets->RegisterViewClass<MyWidget>("MyWidget");   // classes creatable by WebDriver
// then configure and start the server, see tests/Headers_Qt6_Minimal.h
```

## gyp (legacy)
* The build instructions are detailed in the wiki: https://github.com/cisco-open-source/qtwebdriver/wiki/Build-And-Run

## Releases
* Release notes and pre-built binaries are in the Releases section: https://github.com/cisco-open-source/qtwebdriver/releases

# Other links
* An example how to customize QtWebDriver in `src/Test/main.cc`   
* [Doxygen](http://cisco-open-source.github.io/qtwebdriver/html)  
* [Wiki](https://github.com/cisco-open-source/qtwebdriver/wiki)  
* Mailing list: qtwebdriver-users@external.cisco.com

# License
LGPLv2.1
