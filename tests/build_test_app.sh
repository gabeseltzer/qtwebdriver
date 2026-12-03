#!/bin/bash

# Builds the Qt 5 test application (qt_widgets_test_app.cpp) with embedded QtWebDriver.
# For Qt 6 use build_qt6_app_embedded.sh (qt6_widgets_test_app.cpp).
#
# Prerequisite: the QtWebDriver static libraries, built with the same Qt 5, e.g.
#   cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=<Qt 5 prefix> -DWD_QT_VERSION=5
#   cmake --build out/cmake -j
#
# Environment variables (all optional):
#   QT_PATH    Qt 5 installation prefix (default: the first Qt 5 qmake found in PATH:
#              qmake-qt5, qmake5, qmake)
#   WD_BUILD   directory with libWebDriver_core.a, libWebDriver_extension_qt_base.a
#              and libchromium_base.a (default: <repo>/out/cmake/libs)
#   OUT_DIR    where the moc file and the executable are written
#              (default: <repo>/out/qt_widgets_test_app)

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
WD_ROOT="$(dirname "$SCRIPT_DIR")"
WD_BUILD="${WD_BUILD:-$WD_ROOT/out/cmake/libs}"
OUT_DIR="${OUT_DIR:-$WD_ROOT/out/qt_widgets_test_app}"

# Finds a working qmake of Qt 5
QMAKE=""
if [ -n "$QT_PATH" ]; then
    candidates="$QT_PATH/bin/qmake"
else
    candidates="qmake-qt5 qmake5 qmake"
fi
for candidate in $candidates; do
    if command -v "$candidate" &> /dev/null; then
        version="$("$candidate" -query QT_VERSION 2>/dev/null || true)"
        case "$version" in
            5.*) QMAKE="$(command -v "$candidate")"; break ;;
            "") ;;
            *) echo "Skipping $candidate: Qt $version is not Qt 5" ;;
        esac
    fi
done
if [ -z "$QMAKE" ]; then
    echo "Error: no Qt 5 qmake found. Set QT_PATH to the Qt 5 installation prefix"
    echo "(for Qt 6 use build_qt6_app_embedded.sh)"
    exit 1
fi

QT_VERSION="$("$QMAKE" -query QT_VERSION)"
QT_HEADERS="$("$QMAKE" -query QT_INSTALL_HEADERS)"
QT_LIBS="$("$QMAKE" -query QT_INSTALL_LIBS)"
QT_BINS="$("$QMAKE" -query QT_HOST_BINS 2>/dev/null || "$QMAKE" -query QT_INSTALL_BINS)"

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

# The source is compiled from a copy in OUT_DIR: it includes "qt_widgets_test_app.moc", and a quoted include
# is looked up next to the including file first, so a stale moc file next to the original source
# (generated with another Qt version) would be picked up instead of the fresh one.
cp "$SCRIPT_DIR/qt_widgets_test_app.cpp" "$OUT_DIR/qt_widgets_test_app.cpp"

echo "Running moc..."
"$QT_BINS/moc" "$OUT_DIR/qt_widgets_test_app.cpp" -o "$OUT_DIR/qt_widgets_test_app.moc"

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
    -I"$QT_HEADERS" \
    -I"$QT_HEADERS/QtCore" \
    -I"$QT_HEADERS/QtGui" \
    -I"$QT_HEADERS/QtWidgets" \
    -I"$QT_HEADERS/QtNetwork" \
    -I"$QT_HEADERS/QtConcurrent" \
    -I"$WD_ROOT/inc" \
    -I"$WD_ROOT/src/webdriver" \
    -I"$SCRIPT_DIR" \
    "$OUT_DIR/qt_widgets_test_app.cpp" \
    -o "$OUT_DIR/qt_widgets_test_app" \
    -L"$QT_LIBS" \
    "$WD_BUILD/libWebDriver_core.a" \
    "$WD_BUILD/libWebDriver_extension_qt_base.a" \
    "$WD_BUILD/libchromium_base.a" \
    -lQt5Core \
    -lQt5Gui \
    -lQt5Widgets \
    -lQt5Network \
    -lpthread \
    -ldl \
    -Wl,-rpath,"$QT_LIBS"

echo "Build successful! Binary: $OUT_DIR/qt_widgets_test_app"
echo "To run: $SCRIPT_DIR/run_test_app.sh (or $OUT_DIR/qt_widgets_test_app --port=9517)"
