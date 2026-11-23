# Equivalent of wd_ext_qt.gyp (and src/third_party/mimetypes-qt4/mimetypes-qt4.gyp):
#   WebDriver_extension_qt_base[_shared]
#   WebDriver_extension_qt_web[_shared]
#   WebDriver_extension_qt_quick[_shared]
#   WebDriver_extension_qt_quick_web[_shared]
#   mimetypes-qt4 (Qt 4 only)

# The quick and web extensions (and the test executables) use symbols from the
# QWidget base extension, so it is always built when any of them is enabled.
set(WD_BUILD_EXT_QT_BASE OFF)
if(WD_CONFIG_QWIDGET_BASE OR WD_CONFIG_QUICK OR WD_CONFIG_WEBKIT OR WD_BUILD_TESTS)
  set(WD_BUILD_EXT_QT_BASE ON)
endif()

set(_wd_ext_include_dirs
  PUBLIC  ${CMAKE_CURRENT_SOURCE_DIR}/inc
  PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src)

# ---------------------------------------------------------------------------
# mimetypes-qt4 (QMimeDatabase backport, only needed with Qt 4)
# ---------------------------------------------------------------------------
if(WD_BUILD_EXT_QT_BASE AND WD_QT_VERSION EQUAL 4)
  set(_mt_dir src/third_party/mimetypes-qt4)
  set(MIMETYPES_QT4_SOURCES
    ${_mt_dir}/io/qstandardpaths.cpp
    ${_mt_dir}/mimetypes/qmimedatabase.cpp
    ${_mt_dir}/mimetypes/qmimetype.cpp
    ${_mt_dir}/mimetypes/qmimemagicrulematcher.cpp
    ${_mt_dir}/mimetypes/qmimetypeparser.cpp
    ${_mt_dir}/mimetypes/qmimemagicrule.cpp
    ${_mt_dir}/mimetypes/qmimeglobpattern.cpp
    ${_mt_dir}/mimetypes/qmimeprovider.cpp
  )
  if(WIN32)
    list(APPEND MIMETYPES_QT4_SOURCES ${_mt_dir}/io/qstandardpaths_win.cpp ${_mt_dir}/io/qsystemlibrary.cpp)
  elseif(APPLE)
    list(APPEND MIMETYPES_QT4_SOURCES ${_mt_dir}/io/qstandardpaths_mac.cpp)
  else()
    list(APPEND MIMETYPES_QT4_SOURCES ${_mt_dir}/io/qstandardpaths_unix.cpp)
  endif()
  wd_qt_add_resources(_mt_rcc ${_mt_dir}/mimetypes/mimetypes.qrc)

  wd_add_library(mimetypes-qt4 SOURCES ${MIMETYPES_QT4_SOURCES} ${_mt_rcc})
  target_include_directories(mimetypes-qt4_objects PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/${_mt_dir}/include
    ${CMAKE_CURRENT_SOURCE_DIR}/${_mt_dir}/mimetypes
    ${CMAKE_CURRENT_SOURCE_DIR}/${_mt_dir}/io)
  wd_qt_targets(_qt_libs Core)
  target_link_libraries(mimetypes-qt4_objects PUBLIC ${_qt_libs})
endif()

# ---------------------------------------------------------------------------
# WebDriver_extension_qt_base
# ---------------------------------------------------------------------------
if(WD_BUILD_EXT_QT_BASE)
  wd_qt_wrap_cpp(_moc
    inc/extension_qt/q_view_runner.h
    src/webdriver/extension_qt/q_event_filter.h
    inc/extension_qt/vncclient.h
  )
  set(_deps WebDriver_core chromium_base)
  if(WD_QT_VERSION EQUAL 4)
    list(APPEND _deps mimetypes-qt4)
  endif()

  wd_add_library(WebDriver_extension_qt_base DEPENDS ${_deps} SOURCES
    src/webdriver/extension_qt/q_content_type_resolver.cc
    src/webdriver/extension_qt/q_view_runner.cc
    src/webdriver/extension_qt/q_proxy_parser.cc
    src/webdriver/extension_qt/q_key_converter.cc
    src/webdriver/extension_qt/q_session_lifecycle_actions.cc
    src/webdriver/extension_qt/widget_view_util.cc
    src/webdriver/extension_qt/common_util.cc
    src/webdriver/extension_qt/widget_view_handle.cc
    src/webdriver/extension_qt/widget_element_handle.cc
    src/webdriver/extension_qt/q_view_executor.cc
    src/webdriver/extension_qt/widget_view_creator.cc
    src/webdriver/extension_qt/widget_view_executor.cc
    src/webdriver/extension_qt/widget_view_enumerator.cc
    src/webdriver/extension_qt/widget_view_visualizer.cc
    src/webdriver/extension_qt/shutdown_command.cc
    src/webdriver/extension_qt/q_event_filter.cc
    src/vnc/vncclient.cc
    src/webdriver/extension_qt/uinput_manager.cc
    src/third_party/des/d3des.c
    src/vnc/vncserverparameters.cc
    src/webdriver/extension_qt/vnc_event_dispatcher.cc
    src/webdriver/extension_qt/wd_event_dispatcher.cc
    src/webdriver/extension_qt/uinput_event_dispatcher.cc
    ${_moc}
  )
  target_include_directories(WebDriver_extension_qt_base_objects ${_wd_ext_include_dirs})
  wd_qt_targets(_qt_libs Core Gui Widgets Network Concurrent)
  if(WD_QT_VERSION EQUAL 4)
    wd_qt_targets(_qt_xml Xml)
    list(APPEND _qt_libs ${_qt_xml})
  endif()
  target_link_libraries(WebDriver_extension_qt_base_objects PUBLIC ${_qt_libs})
endif()

# ---------------------------------------------------------------------------
# WebDriver_extension_qt_web
# ---------------------------------------------------------------------------
if(WD_CONFIG_WEBKIT)
  wd_qt_wrap_cpp(_moc
    src/webdriver/extension_qt/web_view_visualizer.h
    inc/extension_qt/qwebviewext.h
    src/webdriver/extension_qt/qwebkit_proxy.h
    inc/extension_qt/qnetwork_access_manager_tracer.h
  )
  wd_add_library(WebDriver_extension_qt_web DEPENDS WebDriver_extension_qt_base SOURCES
    src/webdriver/extension_qt/web_view_creator.cc
    src/webdriver/extension_qt/web_view_executor.cc
    src/webdriver/extension_qt/web_view_enumerator.cc
    src/webdriver/extension_qt/web_view_visualizer.cc
    src/webdriver/extension_qt/qwebviewext.cc
    src/webdriver/extension_qt/web_view_util.cc
    src/webdriver/extension_qt/qwebkit_proxy.cc
    src/webdriver/extension_qt/qnetwork_access_manager_tracer.cc
    src/webdriver/extension_qt/graphics_web_view_handle.cc
    src/webdriver/extension_qt/graphics_web_view_enumerator.cc
    src/webdriver/extension_qt/graphics_web_view_executor.cc
    src/third_party/webdriver/atoms.cc
    ${_moc}
  )
  target_include_directories(WebDriver_extension_qt_web_objects ${_wd_ext_include_dirs})
  wd_qt_targets(_qt_libs Core Gui Widgets Network WebKit WebKitWidgets)
  target_link_libraries(WebDriver_extension_qt_web_objects PUBLIC ${_qt_libs})
endif()

# ---------------------------------------------------------------------------
# WebDriver_extension_qt_quick
# ---------------------------------------------------------------------------
if(WD_CONFIG_QUICK)
  wd_qt_wrap_cpp(_moc src/webdriver/extension_qt/qml_objname_util.h)
  if(WD_QT_VERSION GREATER_EQUAL 5)
    set(_quick_sources
      src/webdriver/extension_qt/qwindow_view_handle.cc
      src/webdriver/extension_qt/qwindow_view_executor.cc
      src/webdriver/extension_qt/quick2_view_creator.cc
      src/webdriver/extension_qt/quick2_view_enumerator.cc
      src/webdriver/extension_qt/quick2_view_executor.cc
    )
    wd_qt_targets(_qt_libs Core Gui Widgets Network Qml Quick)
  else()
    set(_quick_sources
      src/webdriver/extension_qt/qml_view_creator.cc
      src/webdriver/extension_qt/qml_view_enumerator.cc
      src/webdriver/extension_qt/qml_view_executor.cc
    )
    wd_qt_targets(_qt_libs Core Gui Network Xml Declarative)
  endif()
  wd_add_library(WebDriver_extension_qt_quick DEPENDS WebDriver_extension_qt_base SOURCES
    ${_quick_sources}
    src/webdriver/extension_qt/qml_view_util.cc
    src/webdriver/extension_qt/qml_objname_util.cc
    ${_moc}
  )
  target_include_directories(WebDriver_extension_qt_quick_objects ${_wd_ext_include_dirs})
  target_link_libraries(WebDriver_extension_qt_quick_objects PUBLIC ${_qt_libs})
endif()

# ---------------------------------------------------------------------------
# WebDriver_extension_qt_quick_web (only meaningful with Qt 4 / QtDeclarative)
# ---------------------------------------------------------------------------
if(WD_CONFIG_QUICK AND WD_CONFIG_WEBKIT)
  if(WD_QT_VERSION GREATER_EQUAL 5)
    # TODO: Quick2 support (same as the gyp build)
    set(_quick_web_sources src/webdriver/dummy.cc)
    wd_qt_targets(_qt_libs Core)
  else()
    wd_qt_wrap_cpp(_moc inc/extension_qt/qdeclarativewebview.h)
    set(_quick_web_sources
      src/webdriver/extension_qt/declarative_item_view_handle.cc
      src/webdriver/extension_qt/qdeclarativewebview.cc
      src/webdriver/extension_qt/qml_web_view_enumerator.cc
      src/webdriver/extension_qt/qml_web_view_executor.cc
      ${_moc}
    )
    wd_qt_targets(_qt_libs Core Gui Network Declarative WebKit)
  endif()
  wd_add_library(WebDriver_extension_qt_quick_web
    DEPENDS WebDriver_extension_qt_quick WebDriver_extension_qt_web
    SOURCES ${_quick_web_sources})
  target_include_directories(WebDriver_extension_qt_quick_web_objects ${_wd_ext_include_dirs})
  target_link_libraries(WebDriver_extension_qt_quick_web_objects PUBLIC ${_qt_libs})
endif()
