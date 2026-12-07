# Qt 6 Support in QtWebDriver

## Overview

QtWebDriver now supports Qt 6 in addition to Qt 4 and Qt 5. This document describes how to build and use QtWebDriver with Qt 6.

## Configuration

### Sample Configuration File

A sample configuration file for Qt 6 is provided: `qt6_sample_config.gypi`

To use it, copy it to your build configuration:
```bash
cp qt6_sample_config.gypi wd_config.gypi
```

Then edit `wd_config.gypi` to match your Qt 6 installation paths:
- `QT_INC_PATH`: Path to Qt 6 include files
- `QT_BIN_PATH`: Path to Qt 6 binaries
- `QT_LIBEXEC_PATH`: Path to Qt 6 libexec (where moc, uic, rcc are located)
- `QT_LIB_PATH`: Path to Qt 6 libraries

### Key Configuration Variables

- `QT5`: Set to `'0'` for Qt 6
- `QT6`: Set to `'1'` for Qt 6
- `WD_CONFIG_WEBKIT`: Should be `'0'` for Qt 6 (QtWebKit is not available in Qt 6)
- `WD_CONFIG_QUICK`: Can be `'1'` to enable Qt Quick/QML support
- `WD_CONFIG_QWIDGET_BASE`: Can be `'1'` to enable Qt Widgets support

## Building with Qt 6

### Using CMake

```bash
cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=/opt/Qt/6.8.8/gcc_64
cmake --build out/cmake -j
```

See the [Readme](Readme.md#cmake) for the available options.

### Using gyp (legacy)

1. Install Qt 6 on your system
2. Copy and configure the Qt 6 configuration file:
   ```bash
   cp qt6_sample_config.gypi wd_config.gypi
   # Edit wd_config.gypi with your Qt 6 paths
   ```
3. Build QtWebDriver:
   ```bash
   ./build.sh
   ```

## Qt 6 Test Application

A test application is provided in `tests/qt_widgets_test_app.cpp` to verify Qt 6 functionality.

### Building the Test Application

`tests/build_qt6_app_embedded.sh`, see the integration section below.

### Test Application Features

The test application includes:
- Interactive buttons (Hello, Goodbye, Clear)
- Counter with increment/decrement/reset
- Text input and submission
- Result display area

All widgets have object names set for easy WebDriver automation:
- `btn-hello`, `btn-goodbye`, `btn-clear`
- `btn-increment`, `btn-decrement`, `btn-reset`
- `btn-submit`
- `counter` (label)
- `text-input` (line edit)
- `result-text` (result label)

## Usage with Qt 6 Applications

### Option 1: Embedded QtWebDriver (Following Wiki Approach)

Embed QtWebDriver directly into your Qt 6 application following the [QtWebDriver wiki](https://github.com/cisco-open-source/qtwebdriver/wiki/Use-QtWebDriver-to-run-your-application):

**Prerequisites:**
1. Build QtWebDriver with Qt 6 support:
   ```bash
   cp qt6_sample_config.gypi wd_config.gypi
   # Edit wd_config.gypi with your Qt 6 paths
   ./build.sh
   ```

2. Include QtWebDriver headers in your application:
   ```cpp
   #include <QApplication>
   #include <QMainWindow>
   // ... other Qt headers

   #include "wd_core_only.h"
   ```

3. Initialize QtWebDriver in main():
   ```cpp
   int main(int argc, char *argv[]) {
       base::AtExitManager exit;
       
       QApplication app(argc, argv);
       app.setQuitOnLastWindowClosed(false);
       
       // Initialize QtWebDriver
       wd_helpers::setup(argc, argv);
       
       // Your application code
       return app.exec();
   }
   ```

4. Build and link (Qt 6 from `qmake6` in PATH or `QT_PATH`). The script expects the CMake build of the
   libraries in `out/cmake/libs` (`cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=<Qt 6 prefix> && cmake --build out/cmake -j`);
   for a gyp build set `WD_BUILD=out/desktop/release/Default`:
   ```bash
   cd tests
   ./build_qt6_app_embedded.sh
   ```

5. Run:
   ```bash
   ./out/qt6_widgets_test_app_embedded/qt6_widgets_test_app_embedded --port=9517
   ```

**Note:** Put only `<repo>/inc` and `<repo>/src/webdriver` on the include path, never `<repo>/inc/base` (its `time.h` shadows the system header). See `tests/QT6_INTEGRATION_FINDINGS.md` for the compiler flags and details.

### Option 2: WebDriver creates the application (Alternative)

Register the widget class of your application in a WebDriver build
(`ViewCreator::RegisterViewClass<MyWidget>("MyWidget")`, see `src/Test/main.cc`) and let the server
create it with `driver.get("qtwidget://MyWidget")`. The application code is not modified, but its
lifecycle is controlled by WebDriver.

Example: `tests/qt_widgets_test_server.cpp` registers the test window `TestWindow`
(`tests/qt_widgets_test_window.h`), built with `tests/build_qt6_app_registered.sh` (Qt 5: `build_qt5_app_registered.sh`) and tested with
`tests/test_qt_widgets_created.py`. See `tests/QT6_INTEGRATION_FINDINGS.md`.

## Known Limitations

### QtWebKit Support

QtWebKit is not available in Qt 6. Set `WD_CONFIG_WEBKIT: '0'` in your configuration.

### Embedding Considerations

The Qt 6 test application (`qt_widgets_test_app.cpp`) demonstrates the embedded approach following the wiki instructions.

**Build requirements for embedding:**
- QtWebDriver must be built first with Qt 6 support
- Use the provided `build_qt6_app_embedded.sh` script
- Link against: `libWebDriver_core.a`, `libWebDriver_extension_qt_base.a`, `libchromium_base.a`

If you encounter compilation issues, check the include path and compiler flags described in `tests/QT6_INTEGRATION_FINDINGS.md`, or use Option 2.

## Compatibility Notes

- **C++ Standard**: Qt 6 requires C++17. QtWebDriver's build system has been updated to use `-std=gnu++17`.
- **Qt Modules**: Qt 6 has reorganized modules. Ensure you link against the correct Qt 6 modules.
- **Metatype System**: Qt 6 has a new metatype registration system. The source code includes Qt 6-specific version checks to handle this.

## Migration from Qt 5

If migrating from Qt 5:

1. Update your configuration file from `qt5_sample_config.gypi` to `qt6_sample_config.gypi`
2. Set `QT5: '0'` and `QT6: '1'`
3. Set `WD_CONFIG_WEBKIT: '0'` (QtWebKit not available in Qt 6)
4. Update Qt paths to point to Qt 6 installation
5. Add `QT_LIBEXEC_PATH` to point to Qt 6 libexec directory
6. Rebuild QtWebDriver

## Source Code Compatibility

The QtWebDriver source code includes runtime version checks for Qt 6 compatibility:
```cpp
#if (QT_VERSION >= QT_VERSION_CHECK(6, 0, 0))
    // Qt 6 specific code
#else
    // Qt 4/5 code
#endif
```

Files with Qt 6 compatibility updates:
- `src/vnc/vncclient.cc`
- `src/webdriver/extension_qt/widget_view_executor.cc`
- `src/webdriver/extension_qt/quick2_view_executor.cc`
- `src/webdriver/extension_qt/q_view_executor.cc`
- `src/third_party/mimetypes-qt4/mimetypes/qmimetype.h`

## Troubleshooting

### Build Errors

If you encounter build errors:
1. Verify Qt 6 is properly installed: `qmake6 --version` or `qmake -version`
2. Check that all paths in `wd_config.gypi` are correct
3. Ensure `QT6: '1'` is set in your configuration
4. Verify `QT_LIBEXEC_PATH` points to the directory containing moc, uic, rcc

### Runtime Issues

If QtWebDriver cannot connect to your Qt 6 application:
1. Ensure the application has object names set on widgets
2. Verify the application name is set correctly
3. Check that QtWebDriver server is running on the expected port

## References

- [QtWebDriver Wiki](https://github.com/cisco-open-source/qtwebdriver/wiki)
- [Qt 6 Documentation](https://doc.qt.io/qt-6/)
- [Qt 6 Migration Guide](https://doc.qt.io/qt-6/portingguide.html)
