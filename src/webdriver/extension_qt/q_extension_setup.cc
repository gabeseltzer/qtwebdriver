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

#include "extension_qt/q_extension_setup.h"

#include <QtCore/qglobal.h>
#if (QT_VERSION >= QT_VERSION_CHECK(5, 0, 0))
#include <QtWidgets/QWidget>
#else
#include <QtGui/QWidget>
#endif

#include "webdriver_session.h"
#include "webdriver_view_enumerator.h"
#include "webdriver_view_factory.h"
#include "webdriver_view_runner.h"
#include "webdriver_view_transitions.h"
#include "extension_qt/q_session_lifecycle_actions.h"
#include "extension_qt/q_view_runner.h"
#include "extension_qt/widget_view_creator.h"
#include "extension_qt/widget_view_enumerator.h"
#include "extension_qt/widget_view_executor.h"

namespace webdriver {

void RegisterQtRuntime() {
    static bool registered = false;
    if (registered)
        return;
    registered = true;

    ViewRunner::RegisterCustomRunner<QViewRunner>();
    SessionLifeCycleActions::RegisterCustomLifeCycleActions<QSessionLifeCycleActions>();
    ViewTransitionManager::SetURLTransitionAction(new URLTransitionAction_CloseOldView());
}

QWidgetViewCreator* RegisterWidgetExtension() {
    RegisterQtRuntime();

    QWidgetViewCreator* creator = new QWidgetViewCreator();
    creator->RegisterViewClass<QWidget>("QWidget");

    ViewFactory::GetInstance()->AddViewCreator(creator);
    ViewEnumerator::AddViewEnumeratorImpl(new WidgetViewEnumeratorImpl());
    ViewCmdExecutorFactory::GetInstance()->AddViewCmdExecutorCreator(new QWidgetViewCmdExecutorCreator());

    return creator;
}

}  // namespace webdriver
