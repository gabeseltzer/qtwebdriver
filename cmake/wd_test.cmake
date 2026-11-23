# Equivalent of wd_test.gyp: test_widgets and the WebDriver test executables
#   test_WD_hybrid                           -> WebDriver                      (needs WD_CONFIG_WEBKIT)
#   test_WD_hybrid_noWebkit                  -> WebDriver_noWebkit
#   test_WD_hybrid_noWebkit_with_shared_libs -> WebDriver_noWebkit_sharedLibs (needs WD_BUILD_SHARED_LIBS)
#   test_android_WD_QML / _Widgets           -> libAndroidWD_QML.so / libAndroidWD_Widgets.so (Android)
#   test_ios_WD                              -> WebDriver_ios.app (iOS)

set(_t src/Test)

# ---------------------------------------------------------------------------
# test_widgets
# ---------------------------------------------------------------------------
set(_test_moc_headers
  ${_t}/ClickTest.h
  ${_t}/ClickScrollingTest.h
  ${_t}/WindowTest.h
  ${_t}/FindingTest.h
  ${_t}/CoordinatesTest.h
  ${_t}/ElementAttributeTest.h
  ${_t}/ElementSelectingTest.h
  ${_t}/TypingTest.h
  ${_t}/BasicKeyboardInterfaceTest.h
  ${_t}/TextHandlingTest.h
  ${_t}/FormHandlingTest.h
  ${_t}/XPathElementFindingTest.h
  ${_t}/StaleElementReferenceTest.h
  ${_t}/VisibilityTest.h
  ${_t}/RestyledLabel.h
  ${_t}/DragableWidget.h
  ${_t}/BasicMouseInterfaceTest.h
  ${_t}/TouchTest.h
  ${_t}/MenuTest.h
)
set(_test_sources
  ${_t}/ClickTest.cc
  ${_t}/ClickScrollingTest.cc
  ${_t}/WindowTest.cc
  ${_t}/FindingTest.cc
  ${_t}/CoordinatesTest.cc
  ${_t}/ElementAttributeTest.cc
  ${_t}/ElementSelectingTest.cc
  ${_t}/TypingTest.cc
  ${_t}/BasicKeyboardInterfaceTest.cc
  ${_t}/TextHandlingTest.cc
  ${_t}/FormHandlingTest.cc
  ${_t}/XPathElementFindingTest.cc
  ${_t}/StaleElementReferenceTest.cc
  ${_t}/VisibilityTest.cc
  ${_t}/RestyledLabel.cc
  ${_t}/DragableWidget.cc
  ${_t}/BasicMouseInterfaceTest.cc
  ${_t}/TouchTest.cc
  ${_t}/MenuTest.cc
)
set(_test_qt_modules Core Gui Widgets Network Concurrent)

if(WD_QT5 AND WD_CONFIG_PLAYER)
  list(APPEND _test_moc_headers ${_t}/VideoTest.h)
  list(APPEND _test_sources ${_t}/VideoTest.cc)
  list(APPEND _test_qt_modules Multimedia MultimediaWidgets)
endif()
if(WD_QT_VERSION EQUAL 4 AND NOT CMAKE_SYSTEM_NAME STREQUAL "Android")
  list(APPEND _test_moc_headers ${_t}/WindowWithDeclarativeViewTest.h)
  list(APPEND _test_sources ${_t}/WindowWithDeclarativeViewTest.cc)
  list(APPEND _test_qt_modules Declarative)
endif()
# Headers.h includes the Quick/QML extension headers unconditionally.
if(WD_QT_VERSION GREATER_EQUAL 5)
  list(APPEND _test_qt_modules Qml Quick)
endif()

wd_qt_wrap_cpp(_test_moc ${_test_moc_headers})
wd_qt_wrap_ui(_test_ui ${_t}/ClickScrollingTest.ui ${_t}/ElementSelectingTest.ui)

add_library(test_widgets STATIC ${_test_sources} ${_test_moc} ${_test_ui})
target_include_directories(test_widgets PUBLIC
  ${CMAKE_CURRENT_SOURCE_DIR}/inc
  ${CMAKE_CURRENT_BINARY_DIR})
wd_qt_targets(_test_qt_libs ${_test_qt_modules})
target_link_libraries(test_widgets PUBLIC wd_build_options ${_test_qt_libs})

# ---------------------------------------------------------------------------
# Helper for the test executables / libraries
# ---------------------------------------------------------------------------
set(_test_main ${_t}/main.cc)
if(NOT WD_BUILD_MONGOOSE)
  list(APPEND _test_main ${WD_MONGOOSE_SOURCE})
endif()

# _wd_test_link(<target> <suffix>): links test_widgets and the WebDriver libraries.
# <suffix> is "" for the static WebDriver libraries or "_shared" for the shared ones.
function(_wd_test_link target suffix)
  set(_libs)
  if(WD_CONFIG_QUICK)
    list(APPEND _libs WebDriver_extension_qt_quick${suffix})
  else()
    target_compile_definitions(${target} PRIVATE QT_NO_QML)
  endif()
  list(APPEND _libs WebDriver_extension_qt_base${suffix} WebDriver_core${suffix} chromium_base${suffix})
  target_link_libraries(${target} PRIVATE test_widgets ${_libs})
endfunction()

if(CMAKE_SYSTEM_NAME STREQUAL "Android")
  add_library(test_android_WD_QML SHARED ${_test_main})
  set_target_properties(test_android_WD_QML PROPERTIES OUTPUT_NAME AndroidWD_QML)
  _wd_test_link(test_android_WD_QML "")

  add_library(test_android_WD_Widgets SHARED ${_test_main})
  set_target_properties(test_android_WD_Widgets PROPERTIES OUTPUT_NAME AndroidWD_Widgets)
  target_compile_definitions(test_android_WD_Widgets PRIVATE QT_NO_QML)
  target_link_libraries(test_android_WD_Widgets PRIVATE
    test_widgets WebDriver_extension_qt_base WebDriver_core chromium_base)

  list(APPEND WD_INSTALL_EXECUTABLES test_android_WD_QML test_android_WD_Widgets)
elseif(IOS)
  add_executable(test_ios_WD MACOSX_BUNDLE ${_test_main})
  set_target_properties(test_ios_WD PROPERTIES OUTPUT_NAME WebDriver_ios)
  _wd_test_link(test_ios_WD "")
  list(APPEND WD_INSTALL_EXECUTABLES test_ios_WD)
else()
  # WebDriver_noWebkit
  add_executable(test_WD_hybrid_noWebkit ${_test_main})
  set_target_properties(test_WD_hybrid_noWebkit PROPERTIES OUTPUT_NAME WebDriver_noWebkit)
  _wd_test_link(test_WD_hybrid_noWebkit "")
  list(APPEND WD_INSTALL_EXECUTABLES test_WD_hybrid_noWebkit)

  # WebDriver_noWebkit_sharedLibs
  if(WD_BUILD_SHARED_LIBS)
    add_executable(test_WD_hybrid_noWebkit_with_shared_libs ${_test_main})
    set_target_properties(test_WD_hybrid_noWebkit_with_shared_libs PROPERTIES
      OUTPUT_NAME WebDriver_noWebkit_sharedLibs)
    _wd_test_link(test_WD_hybrid_noWebkit_with_shared_libs "_shared")
    list(APPEND WD_INSTALL_EXECUTABLES test_WD_hybrid_noWebkit_with_shared_libs)
  endif()

  # WebDriver (with WebKit)
  if(WD_CONFIG_WEBKIT)
    set(_hybrid_moc_headers
      ${_t}/WindowWithEmbeddedViewTest.h
      ${_t}/WidgetAndWebViewTest.h
      ${_t}/GraphicsWebViewTest.h
    )
    set(_hybrid_sources
      ${_t}/WindowWithEmbeddedViewTest.cc
      ${_t}/WidgetAndWebViewTest.cc
      ${_t}/GraphicsWebViewTest.cc
    )
    if(WD_QT_VERSION EQUAL 4)
      list(APPEND _hybrid_moc_headers ${_t}/WindowWithSeparatedDeclarativeAndWebViewsTest.h)
      list(APPEND _hybrid_sources ${_t}/WindowWithSeparatedDeclarativeAndWebViewsTest.cc)
    endif()
    wd_qt_wrap_cpp(_hybrid_moc ${_hybrid_moc_headers})

    add_executable(test_WD_hybrid ${_test_main} ${_hybrid_sources} ${_hybrid_moc})
    set_target_properties(test_WD_hybrid PROPERTIES OUTPUT_NAME WebDriver)
    target_compile_definitions(test_WD_hybrid PRIVATE WD_ENABLE_WEB_VIEW=1)
    if(WD_CONFIG_QUICK)
      target_link_libraries(test_WD_hybrid PRIVATE WebDriver_extension_qt_quick_web)
    endif()
    target_link_libraries(test_WD_hybrid PRIVATE WebDriver_extension_qt_web)
    _wd_test_link(test_WD_hybrid "")
    list(APPEND WD_INSTALL_EXECUTABLES test_WD_hybrid)
  endif()
endif()
