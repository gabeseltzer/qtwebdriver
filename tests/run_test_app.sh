#!/bin/bash

# Starts the Qt test application with embedded QtWebDriver (built by build_qt5_app_embedded.sh).
#
# Environment variables (all optional):
#   QT_PATH   Qt 5 installation prefix, only needed if the Qt libraries are not found by the
#             run path stored in the executable
#   OUT_DIR   directory the application was built into (default: <repo>/out/qt5_widgets_test_app)
#   QT_QPA_PLATFORM=offscreen   run without a display
#
# Arguments are passed to the application, e.g. --port=9517 --verbose

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
OUT_DIR="${OUT_DIR:-$(dirname "$SCRIPT_DIR")/out/qt5_widgets_test_app}"

if [ ! -x "$OUT_DIR/qt5_widgets_test_app" ]; then
    echo "Error: $OUT_DIR/qt5_widgets_test_app not found. Run ./build_qt5_app_embedded.sh first"
    exit 1
fi

if [ -n "$QT_PATH" ]; then
    export LD_LIBRARY_PATH="$QT_PATH/lib:$LD_LIBRARY_PATH"
fi

echo "Starting application with embedded QtWebDriver"
echo "WebDriver listens on port 9517 by default (--port=XXXX to change it)"
echo "Press Ctrl+C to stop"

exec "$OUT_DIR/qt5_widgets_test_app" --port=9517 --verbose "$@"
