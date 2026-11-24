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

/*! \file quick2_extension.h
 
Registration of the Qt Quick 2 extension (WebDriver_extension_qt_quick, Qt 5/6).

Example:
\code
webdriver::Quick2ViewCreator* quick = webdriver::RegisterQuick2Extension();
\endcode
*/

#ifndef WEBDRIVER_QUICK2_EXTENSION_H_
#define WEBDRIVER_QUICK2_EXTENSION_H_

#include "extension_qt/quick2_view_creator.h"

namespace webdriver {

/// Registers the Quick 2 view creator, enumerator and command executor
/// (and the Qt runtime, see RegisterQtRuntime()). "QQuickView" is already
/// registered as creatable view class. Call it before RegisterWidgetExtension().
/// The returned creator is owned by the ViewFactory.
Quick2ViewCreator* RegisterQuick2Extension();

}  // namespace webdriver

#endif  // WEBDRIVER_QUICK2_EXTENSION_H_
