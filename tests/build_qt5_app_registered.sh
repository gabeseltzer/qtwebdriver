#!/bin/bash

# Builds the QtWebDriver server that creates the Qt 5 widgets test window itself
# (qt_widgets_test_server.cpp, wiki "Option 2: WebDriver creates the application").
# For Qt 6 use build_qt6_app_registered.sh (same source).
#
# Prerequisite: the QtWebDriver static libraries, built with the same Qt 5, e.g.
#   cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=<Qt 5 prefix> -DWD_QT_VERSION=5
#   cmake --build out/cmake -j
#
# Environment variables (all optional):
#   QT_PATH    Qt 5 installation prefix (default: the first Qt 5 qmake found in PATH:
#              qmake-qt5, qmake5, qmake)
#   WD_BUILD   directory with libWebDriver_core.a, libWebDriver_extension_qt_base.a and
#              libchromium_base.a (default: <repo>/out/cmake/libs)
#   OUT_DIR    where the executable is written (default: <repo>/out/qt5_widgets_test_server)
#
# Run: <OUT_DIR>/qt5_widgets_test_server --port=9517
# The client then creates the window: driver.get("qtwidget://TestWindow")  (see test_qt_widgets_created.py)

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
WD_ROOT="$(dirname "$SCRIPT_DIR")"
WD_BUILD="${WD_BUILD:-$WD_ROOT/out/cmake/libs}"
OUT_DIR="${OUT_DIR:-$WD_ROOT/out/qt5_widgets_test_server}"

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
    echo "(for Qt 6 use build_qt6_app_registered.sh)"
    exit 1
fi

QT_VERSION="$("$QMAKE" -query QT_VERSION)"
QT_HEADERS="$("$QMAKE" -query QT_INSTALL_HEADERS)"
QT_LIBS="$("$QMAKE" -query QT_INSTALL_LIBS)"
MOC="$("$QMAKE" -query QT_HOST_BINS 2>/dev/null || "$QMAKE" -query QT_INSTALL_BINS)/moc"

echo "Building the QtWebDriver server with the registered test window..."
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

# The moc file of the window class is generated into OUT_DIR, not next to the source
"$MOC" "$SCRIPT_DIR/qt_widgets_test_window.h" -o "$OUT_DIR/moc_qt_widgets_test_window.cpp"

# Only <repo>/inc and <repo>/src/webdriver go onto the include path, see build_qt5_app_embedded.sh
echo "Compiling..."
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
    "$SCRIPT_DIR/qt_widgets_test_server.cpp" \
    "$OUT_DIR/moc_qt_widgets_test_window.cpp" \
    -o "$OUT_DIR/qt5_widgets_test_server" \
    -L"$QT_LIBS" \
    "$WD_BUILD/libWebDriver_extension_qt_base.a" \
    "$WD_BUILD/libWebDriver_core.a" \
    "$WD_BUILD/libchromium_base.a" \
    -lQt5Core \
    -lQt5Gui \
    -lQt5Widgets \
    -lQt5Network \
    -lpthread \
    -ldl \
    -Wl,-rpath,"$QT_LIBS"

echo "Build successful! Binary: $OUT_DIR/qt5_widgets_test_server"
echo "To run: $OUT_DIR/qt5_widgets_test_server --port=9517"
