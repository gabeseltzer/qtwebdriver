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

#include "extension_qt/quick2_extension.h"

#include <QtQuick/QQuickView>

#include "webdriver_view_enumerator.h"
#include "webdriver_view_factory.h"
#include "extension_qt/q_extension_setup.h"
#include "extension_qt/quick2_view_creator.h"
#include "extension_qt/quick2_view_enumerator.h"
#include "extension_qt/quick2_view_executor.h"

namespace webdriver {

Quick2ViewCreator* RegisterQuick2Extension() {
    RegisterQtRuntime();

    Quick2ViewCreator* creator = new Quick2ViewCreator();
    creator->RegisterViewClass<QQuickView>("QQuickView");

    ViewFactory::GetInstance()->AddViewCreator(creator);
    ViewEnumerator::AddViewEnumeratorImpl(new Quick2ViewEnumeratorImpl());
    ViewCmdExecutorFactory::GetInstance()->AddViewCmdExecutorCreator(new Quick2ViewCmdExecutorCreator());

    return creator;
}

}  // namespace webdriver
