/****************************************************************************
**
** QtWebDriver server that creates the Qt 6 widgets test window itself
** (wiki "Option 2: WebDriver creates the application").
**
** The application class TestWindow (qt6_widgets_test_window.h) is not modified and is not started
** by this program. It is registered as a view class, and a client makes the server create it with
**   driver.get("qtwidget://TestWindow")
**
****************************************************************************/

#include <iostream>

#include <QApplication>

#include "base/at_exit.h"
#include "base/command_line.h"
#include "webdriver_server.h"
#include "extension_qt/q_extension_setup.h"

#include "qt6_widgets_test_window.h"

int main(int argc, char *argv[]) {
    base::AtExitManager exit;

    QApplication app(argc, argv);
    app.setQuitOnLastWindowClosed(false);

    // Classes the server can create; "QWidget" is registered by default
    webdriver::QWidgetViewCreator* widgets = webdriver::RegisterWidgetExtension();
    widgets->RegisterViewClass<TestWindow>("TestWindow");

    CommandLine cmd_line(CommandLine::NO_PROGRAM);
    cmd_line.InitFromArgv(argc, argv);

    webdriver::Server* server = webdriver::Server::GetInstance();
    if (0 != server->Configure(cmd_line)) {
        std::cerr << "Error while configuring WD server" << std::endl;
        return 1;
    }
    const int startError = server->Start();
    if (startError) {
        std::cerr << "Error while starting server, errorCode " << startError << std::endl;
        return startError;
    }

    return app.exec();
}
