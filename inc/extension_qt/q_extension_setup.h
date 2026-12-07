/****************************************************************************
**
** Copyright © 1992-2014 Cisco and/or its affiliates. All rights reserved.
** All rights reserved.
** 
** $CISCO_BEGIN_LICENSE:LGPL$
**
** GNU Lesser General Public License Usage
** Alternatively, this file may be used under the terms of the GNU Lesser
** General Public License version 2.1 as published by the Free Software
** Foundation and appearing in the file LICENSE.LGPL included in the
** packaging of this file.  Please review the following information to
** ensure the GNU Lesser General Public License version 2.1 requirements
** will be met: http://www.gnu.org/licenses/old-licenses/lgpl-2.1.html.
**
** $CISCO_END_LICENSE$
**
****************************************************************************/

/*! \file q_extension_setup.h
 
Registration of the Qt runtime and of the QWidget extension
(WebDriver_extension_qt_base).

Example:
\code
QApplication app(argc, argv);
// ... register other view extensions here (e.g. RegisterQuick2Extension()) ...
// The widget extension is registered last because other views (e.g. QWebView)
// are QWidgets as well.
webdriver::QWidgetViewCreator* widgets = webdriver::RegisterWidgetExtension();
widgets->RegisterViewClass<MyWidget>("MyWidget");
\endcode
*/

#ifndef WEBDRIVER_QT_EXTENSION_SETUP_H_
#define WEBDRIVER_QT_EXTENSION_SETUP_H_

#include "extension_qt/widget_view_creator.h"

namespace webdriver {

/// Registers the Qt view runner, the Qt session life cycle actions and the
/// URL transition action. Safe to call more than once: only the first call
/// has an effect. It is called by RegisterWidgetExtension() and by the
/// other Qt view extensions; call it directly only for custom view types
/// that do not use one of them. Call it before customizing the URL
/// transition action, as it installs the default one.
void RegisterQtRuntime();

/// Registers the QWidget view creator, enumerator and command executor
/// (and the Qt runtime, see RegisterQtRuntime()). "QWidget" is already
/// registered as creatable view class; register custom widget classes with
/// QWidgetViewCreator::RegisterViewClass(). Call it after the registration
/// of the other view extensions. The returned creator is owned by the
/// ViewFactory.
QWidgetViewCreator* RegisterWidgetExtension();

}  // namespace webdriver

#endif  // WEBDRIVER_QT_EXTENSION_SETUP_H_
