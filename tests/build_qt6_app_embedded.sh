#!/bin/bash

# Builds the Qt 6 test application (qt_widgets_test_app.cpp) with embedded QtWebDriver.
# For Qt 5 use build_qt5_app_embedded.sh (same source).
#
# Prerequisite: the QtWebDriver static libraries, built with the same Qt 6, e.g.
#   cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=<Qt 6 prefix> -DWD_QT_VERSION=6
#   cmake --build out/cmake -j
#
# Environment variables (all optional):
#   QT_PATH    Qt 6 installation prefix (default: the first Qt 6 qmake found in PATH:
#              qmake6, qmake-qt6, qmake)
#   WD_BUILD   directory with libWebDriver_core.a, libWebDriver_extension_qt_base.a
#              and libchromium_base.a (default: <repo>/out/cmake/libs)
#   OUT_DIR    where the moc file and the executable are written
#              (default: <repo>/out/qt6_widgets_test_app_embedded)

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
WD_ROOT="$(dirname "$SCRIPT_DIR")"
WD_BUILD="${WD_BUILD:-$WD_ROOT/out/cmake/libs}"
OUT_DIR="${OUT_DIR:-$WD_ROOT/out/qt6_widgets_test_app_embedded}"

# Finds a working qmake of Qt 6
QMAKE=""
if [ -n "$QT_PATH" ]; then
    candidates="$QT_PATH/bin/qmake"
else
    candidates="qmake6 qmake-qt6 qmake"
fi
for candidate in $candidates; do
    if command -v "$candidate" &> /dev/null; then
        version="$("$candidate" -query QT_VERSION 2>/dev/null || true)"
        case "$version" in
            6.*) QMAKE="$(command -v "$candidate")"; break ;;
            "") ;;
            *) echo "Skipping $candidate: Qt $version is not Qt 6" ;;
        esac
    fi
done
if [ -z "$QMAKE" ]; then
    echo "Error: no Qt 6 qmake found. Set QT_PATH to the Qt 6 installation prefix"
    echo "(for Qt 5 use build_qt5_app_embedded.sh)"
    exit 1
fi

QT_VERSION="$("$QMAKE" -query QT_VERSION)"
QT_HEADERS="$("$QMAKE" -query QT_INSTALL_HEADERS)"
QT_LIBS="$("$QMAKE" -query QT_INSTALL_LIBS)"
MOC="$("$QMAKE" -query QT_HOST_LIBEXECS)/moc"

echo "Building Qt Test Application with Embedded QtWebDriver..."
echo "Qt:              $QT_VERSION ($QMAKE)"
echo "WebDriver libs:  $WD_BUILD"
echo "Output:          $OUT_DIR"

for lib in libWebDriver_core.a libWebDriver_extension_qt_base.a libchromium_base.a; do
    if [ ! -f "$WD_BUILD/$lib" ]; then
        echo "Error: $WD_BUILD/$lib not found, build QtWebDriver first (see the top of this script)"
        exit 1
    fi
done

mkdir -p "$OUT_DIR"

# The moc file of the window class is generated into OUT_DIR, not next to the source: a stale
# generated file there would be picked up by other builds as well.
echo "Running moc..."
"$MOC" "$SCRIPT_DIR/qt_widgets_test_window.h" -o "$OUT_DIR/moc_qt_widgets_test_window.cpp"

# Only <repo>/inc and <repo>/src/webdriver go onto the include path. Do not add
# <repo>/inc/base (or other subdirectories of inc): it contains a time.h that would
# shadow the system <time.h> and break <ctime> (and with it Qt's <chrono>).
# gnu++17 (not c++17) is needed because the Chromium base code uses typeof.
# OS_POSIX, QT_NO_OPENGL and __STDC_FORMAT_MACROS are the definitions the QtWebDriver
# CMake targets export to their consumers.
echo "Compiling with QtWebDriver libraries..."
g++ -std=gnu++17 -fPIC \
    -DOS_POSIX \
    -DQT_NO_OPENGL \
    -D__STDC_FORMAT_MACROS \
    -I"$QT_HEADERS" \
    -I"$QT_HEADERS/QtCore" \
    -I"$QT_HEADERS/QtGui" \
    -I"$QT_HEADERS/QtWidgets" \
    -I"$QT_HEADERS/QtNetwork" \
    -I"$WD_ROOT/inc" \
    -I"$WD_ROOT/src/webdriver" \
    -I"$SCRIPT_DIR" \
    "$SCRIPT_DIR/qt_widgets_test_app.cpp" \
    "$OUT_DIR/moc_qt_widgets_test_window.cpp" \
    -o "$OUT_DIR/qt6_widgets_test_app_embedded" \
    -L"$QT_LIBS" \
    "$WD_BUILD/libWebDriver_core.a" \
    "$WD_BUILD/libWebDriver_extension_qt_base.a" \
    "$WD_BUILD/libchromium_base.a" \
    -lQt6Core \
    -lQt6Gui \
    -lQt6Widgets \
    -lQt6Network \
    -lpthread \
    -ldl \
    -Wl,-rpath,"$QT_LIBS"

echo "Build successful! Binary: $OUT_DIR/qt6_widgets_test_app_embedded"
echo "To run: $OUT_DIR/qt6_widgets_test_app_embedded --port=9517"
