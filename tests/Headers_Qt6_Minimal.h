/****************************************************************************
**
** Minimal QtWebDriver Setup for Qt 6 Widgets Only
** A reduced variant of src/Test/Headers.h: the view extension registration is
** done by the library (webdriver::RegisterWidgetExtension()).
**
****************************************************************************/

#ifndef WD_SETUP_MINIMAL_H
#define WD_SETUP_MINIMAL_H

#include <QtCore/QObject>
#include <QtWidgets/QApplication>

#include <iostream>

#include "base/command_line.h"
#include "webdriver_server.h"
#include "extension_qt/q_extension_setup.h"

// Minimal wd_setup for Qt 6 Widgets only. Call it after creating the QApplication.
inline int wd_setup(int argc, char *argv[])
{
    // Register custom widget classes with the returned creator, e.g.
    //   widgets->RegisterViewClass<MyWidget>("MyWidget");
    webdriver::RegisterWidgetExtension();

    CommandLine cmd_line(CommandLine::NO_PROGRAM);
#if defined(OS_WIN)
    for (int var = 0; var < argc; ++var) {
        cmd_line.AppendSwitch(argv[var]);
    }
#elif defined(OS_POSIX)
    cmd_line.InitFromArgv(argc, argv);
#endif

    webdriver::Server* wd_server = webdriver::Server::GetInstance();
    if (0 != wd_server->Configure(cmd_line)) {
        std::cerr << "Error while configuring WD server" << std::endl;
        return 1;
    }

    int startError = wd_server->Start();
    if (startError) {
        std::cerr << "Error while starting server, errorCode " << startError << std::endl;
    }
    return startError;
}

#endif // WD_SETUP_MINIMAL_H
