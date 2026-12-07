#!/bin/bash

# Builds the Qt Quick test application (qt_quick_test_app/) with embedded QtWebDriver.
# Works with Qt 5 and Qt 6; the Qt version is the one of the qmake that is found.
#
# Prerequisite: the QtWebDriver static libraries, built with the same Qt (the Quick extension
# must be enabled, which is the default), e.g.
#   cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=<Qt prefix>
#   cmake --build out/cmake -j
#
# Environment variables (all optional):
#   QT_PATH    Qt installation prefix (default: the first working qmake found in PATH:
#              qmake6, qmake-qt6, qmake-qt5, qmake5, qmake)
#   WD_BUILD   directory with libWebDriver_core.a, libWebDriver_extension_qt_base.a,
#              libWebDriver_extension_qt_quick.a and libchromium_base.a
#              (default: <repo>/out/cmake/libs)
#   OUT_DIR    where the executable and the QML files are written
#              (default: <repo>/out/qt_quick_test_app)
#
# Run: <OUT_DIR>/qt_quick_test_app --port=9517
# Without display: QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software <OUT_DIR>/qt_quick_test_app

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
WD_ROOT="$(dirname "$SCRIPT_DIR")"
APP_DIR="$SCRIPT_DIR/qt_quick_test_app"
WD_BUILD="${WD_BUILD:-$WD_ROOT/out/cmake/libs}"
OUT_DIR="${OUT_DIR:-$WD_ROOT/out/qt_quick_test_app}"

# Finds a working qmake
QMAKE=""
if [ -n "$QT_PATH" ]; then
    candidates="$QT_PATH/bin/qmake"
else
    candidates="qmake6 qmake-qt6 qmake-qt5 qmake5 qmake"
fi
for candidate in $candidates; do
    if command -v "$candidate" &> /dev/null; then
        version="$("$candidate" -query QT_VERSION 2>/dev/null || true)"
        if [ -n "$version" ]; then
            QMAKE="$(command -v "$candidate")"
            break
        fi
    fi
done
if [ -z "$QMAKE" ]; then
    echo "Error: no working qmake found. Set QT_PATH to the Qt installation prefix"
    exit 1
fi

QT_VERSION="$("$QMAKE" -query QT_VERSION)"
QT_MAJOR="${QT_VERSION%%.*}"
QT_HEADERS="$("$QMAKE" -query QT_INSTALL_HEADERS)"
QT_LIBS="$("$QMAKE" -query QT_INSTALL_LIBS)"

case "$QT_MAJOR" in
    5|6) ;;
    *) echo "Error: Qt $QT_VERSION is not supported (Qt 5 or 6 required)"; exit 1 ;;
esac

echo "Building Qt Quick Test Application with Embedded QtWebDriver..."
echo "Qt:              $QT_VERSION ($QMAKE)"
echo "WebDriver libs:  $WD_BUILD"
echo "Output:          $OUT_DIR"

for lib in libWebDriver_core.a libWebDriver_extension_qt_base.a libWebDriver_extension_qt_quick.a libchromium_base.a; do
    if [ ! -f "$WD_BUILD/$lib" ]; then
        echo "Error: $WD_BUILD/$lib not found, build QtWebDriver first (see the top of this script)"
        exit 1
    fi
done

mkdir -p "$OUT_DIR"
cp "$APP_DIR"/*.qml "$OUT_DIR/"

# Qt module include directories (only those that exist in this Qt version)
qt_includes=("-I$QT_HEADERS")
for module in QtCore QtGui QtWidgets QtNetwork QtConcurrent QtQml QtQmlIntegration QtQmlMeta \
              QtQmlModels QtQmlWorkerScript QtQuick QtTest; do
    if [ -d "$QT_HEADERS/$module" ]; then
        qt_includes+=("-I$QT_HEADERS/$module")
    fi
done

qt_libs=("-lQt${QT_MAJOR}Core" "-lQt${QT_MAJOR}Gui" "-lQt${QT_MAJOR}Widgets" "-lQt${QT_MAJOR}Network"
         "-lQt${QT_MAJOR}Qml" "-lQt${QT_MAJOR}Quick")
if [ "$QT_MAJOR" = "6" ]; then
    # The Quick extension injects touch events with QTest
    qt_libs+=("-lQt6Test")
fi

# Only <repo>/inc and <repo>/src/webdriver go onto the include path. Do not add
# <repo>/inc/base (or other subdirectories of inc): it contains a time.h that would
# shadow the system <time.h> and break <ctime>.
# gnu++17 (not c++17) is needed because the Chromium base code uses typeof.
# OS_POSIX, QT_NO_OPENGL and __STDC_FORMAT_MACROS are the definitions the QtWebDriver
# CMake targets export to their consumers.
echo "Compiling with QtWebDriver libraries..."
g++ -std=gnu++17 -fPIC \
    -DOS_POSIX \
    -DQT_NO_OPENGL \
    -D__STDC_FORMAT_MACROS \
    "${qt_includes[@]}" \
    -I"$WD_ROOT/inc" \
    -I"$WD_ROOT/src/webdriver" \
    "$APP_DIR/qt_quick_test_app.cpp" \
    -o "$OUT_DIR/qt_quick_test_app" \
    -L"$QT_LIBS" \
    -Wl,--start-group \
    "$WD_BUILD/libWebDriver_extension_qt_quick.a" \
    "$WD_BUILD/libWebDriver_extension_qt_base.a" \
    "$WD_BUILD/libWebDriver_core.a" \
    "$WD_BUILD/libchromium_base.a" \
    -Wl,--end-group \
    "${qt_libs[@]}" \
    -lpthread \
    -ldl \
    -Wl,-rpath,"$QT_LIBS"

echo "Build successful! Binary: $OUT_DIR/qt_quick_test_app"
echo "To run: $OUT_DIR/qt_quick_test_app --port=9517"
