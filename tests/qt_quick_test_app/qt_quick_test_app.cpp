/****************************************************************************
**
** Qt Quick test application with embedded QtWebDriver (Qt 5 and Qt 6).
** The user interface is main.qml, which is loaded from the directory of the
** executable.
**
****************************************************************************/

#include <iostream>

#include <QtCore/QCoreApplication>
#include <QtCore/QDir>
#include <QtCore/QUrl>
#include <QtGui/QGuiApplication>
#include <QtQml/QQmlError>
#include <QtQuick/QQuickView>

#include "base/at_exit.h"
#include "base/command_line.h"
#include "webdriver_server.h"
#include "extension_qt/quick2_extension.h"

int main(int argc, char *argv[])
{
    base::AtExitManager exit;

    QGuiApplication app(argc, argv);
    app.setQuitOnLastWindowClosed(false);

    webdriver::RegisterQuick2Extension();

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

    QQuickView view;
    view.setTitle("QtWebDriver Quick Test Application");
    view.setResizeMode(QQuickView::SizeRootObjectToView);
    view.setSource(QUrl::fromLocalFile(QDir(QCoreApplication::applicationDirPath()).filePath("main.qml")));
    if (view.status() == QQuickView::Error) {
        for (const QQmlError& error : view.errors())
            std::cerr << error.toString().toStdString() << std::endl;
        return 1;
    }
    view.show();

    return app.exec();
}
