/****************************************************************************
**
** Qt 6 Test Application with Embedded QtWebDriver
**
** This application embeds QtWebDriver server following the wiki approach:
** https://github.com/cisco-open-source/qtwebdriver/wiki/Use-QtWebDriver-to-run-your-application
**
****************************************************************************/

// Qt headers
#include <QApplication>

#include "qt6_widgets_test_window.h"

// QtWebDriver headers
#include "wd_core_only.h"

int main(int argc, char *argv[]) {
    // Initialize QtWebDriver before creating QApplication
    base::AtExitManager exit;

    QApplication app(argc, argv);
    app.setApplicationName("QtWebDriverQt6TestApp");
    app.setOrganizationName("QtWebDriver");

    app.setQuitOnLastWindowClosed(false);

    // Initialize QtWebDriver server (embedded mode)
    // This starts the WebDriver server in the same process
    wd_helpers::setup(argc, argv);

    TestWindow window;
    window.show();

    return app.exec();
}
