# CMake build for QtWebDriver.
#
# This mirrors the gyp build (wd.gyp and friends), which is kept for
# compatibility. Target and output library names match the gyp ones:
#
#   gyp file          CMake file                    targets
#   base.gyp          cmake/chromium_base.cmake     chromium_base[_shared]
#   wd_core.gyp       cmake/wd_core.cmake           WebDriver_core[_shared]
#   wd_ext_qt.gyp     cmake/wd_ext_qt.cmake         WebDriver_extension_qt_*[_shared]
#   wd_test.gyp       cmake/wd_test.cmake           test_widgets, test_WD_hybrid*, ...
#
# Standalone usage:
#   cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=/opt/Qt/6.8.8/gcc_64
#   cmake --build out/cmake -j
#   cmake --install out/cmake --prefix out/dist
#
# Usage as a sub-project (superbuild), either through add_subdirectory() /
# FetchContent, or after installing, through the package config file:
#
#   add_subdirectory(qtwebdriver)             # or: find_package(QtWebDriver REQUIRED)
#   target_link_libraries(my_app PRIVATE QtWebDriver::QtWebDriver)
#
# Exported targets (namespace QtWebDriver::):
#   QtWebDriver / QtWebDriver_shared     umbrella: the core and all enabled extensions
#   chromium_base, WebDriver_core, WebDriver_extension_qt_{base,quick,web,quick_web}
#   and their *_shared variants (when built with WD_BUILD_SHARED_LIBS)

cmake_minimum_required(VERSION 3.16)

project(QtWebDriver VERSION 1.3.3 LANGUAGES C CXX)

if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
  set(WD_IS_TOP_LEVEL ON)
else()
  set(WD_IS_TOP_LEVEL OFF)
endif()

if(APPLE)
  enable_language(OBJCXX)
endif()

include(GNUInstallDirs)

if(WD_IS_TOP_LEVEL AND NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
  set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS Debug Release RelWithDebInfo MinSizeRel)
endif()

# ---------------------------------------------------------------------------
# Options (equivalent of the variables in wd.gypi / wd_common.gypi)
# ---------------------------------------------------------------------------
set(WD_QT_VERSION "" CACHE STRING "Qt major version to use (4, 5 or 6). Empty = autodetect (6, then 5, then 4)")
set_property(CACHE WD_QT_VERSION PROPERTY STRINGS "" 4 5 6)

option(WD_CONFIG_QWIDGET_BASE "Build the QWidget extension (WebDriver_extension_qt_base)" ON)
option(WD_CONFIG_WEBKIT "Build the QtWebKit extension (requires Qt4 or Qt5 < 5.6 with QtWebKit)" OFF)
option(WD_CONFIG_QUICK "Build the QML/Quick extension" ON)
option(WD_CONFIG_PLAYER "Enable the video player support (WD_ENABLE_PLAYER)" OFF)
option(WD_CONFIG_ONE_KEYRELEASE "Enable WD_ENABLE_ONE_KEYRELEASE" OFF)
option(WD_BUILD_MONGOOSE "Compile mongoose into WebDriver_core (otherwise into each executable)" ON)

# Tests, shared variants and installation are opt-in when used as a sub-project.
if(WD_IS_TOP_LEVEL AND CMAKE_SYSTEM_NAME STREQUAL "Linux")
  set(_wd_shared_default ON)
else()
  set(_wd_shared_default OFF)
endif()
option(WD_BUILD_TESTS "Build the WebDriver test executables (desktop) / test libraries (Android)" ${WD_IS_TOP_LEVEL})
option(WD_BUILD_SHARED_LIBS "Additionally build shared variants of the libraries (Linux only in the gyp build)"
       ${_wd_shared_default})
option(WD_INSTALL "Generate the install rules and the QtWebDriver package config files" ${WD_IS_TOP_LEVEL})

if(WD_BUILD_SHARED_LIBS AND WIN32)
  message(FATAL_ERROR "WD_BUILD_SHARED_LIBS is not supported on Windows (symbols are not exported).")
endif()

include(${CMAKE_CURRENT_SOURCE_DIR}/cmake/QtWebDriverQt.cmake)
include(${CMAKE_CURRENT_SOURCE_DIR}/cmake/QtWebDriverBuildOptions.cmake)

# Output layout similar to the gyp "dist" directory (standalone builds only;
# a parent project controls its own output directories).
if(WD_IS_TOP_LEVEL)
  set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/libs")
  set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/libs")
  set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")
endif()

# ---------------------------------------------------------------------------
# Generated version file (replaces the generate_wdversion.py step of build.sh)
# ---------------------------------------------------------------------------
find_package(Python3 REQUIRED COMPONENTS Interpreter)
set(WD_VERSION_FILE "${CMAKE_CURRENT_BINARY_DIR}/generated/webdriver_version.cc")
add_custom_target(wd_version
  COMMAND Python3::Interpreter "${CMAKE_CURRENT_SOURCE_DIR}/generate_wdversion.py" "${WD_VERSION_FILE}"
  BYPRODUCTS "${WD_VERSION_FILE}"
  WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
  COMMENT "Generating webdriver_version.cc"
  VERBATIM)

# ---------------------------------------------------------------------------
# Targets
# ---------------------------------------------------------------------------
include(${CMAKE_CURRENT_SOURCE_DIR}/cmake/chromium_base.cmake)
include(${CMAKE_CURRENT_SOURCE_DIR}/cmake/wd_core.cmake)
include(${CMAKE_CURRENT_SOURCE_DIR}/cmake/wd_ext_qt.cmake)
if(WD_BUILD_TESTS)
  include(${CMAKE_CURRENT_SOURCE_DIR}/cmake/wd_test.cmake)
endif()

# Umbrella targets: the core plus every enabled extension.
set(_wd_umbrella_libs WebDriver_core)
foreach(_lib WebDriver_extension_qt_base WebDriver_extension_qt_quick
             WebDriver_extension_qt_web WebDriver_extension_qt_quick_web)
  if(TARGET ${_lib})
    list(APPEND _wd_umbrella_libs ${_lib})
  endif()
endforeach()

add_library(QtWebDriver INTERFACE)
add_library(QtWebDriver::QtWebDriver ALIAS QtWebDriver)
target_link_libraries(QtWebDriver INTERFACE ${_wd_umbrella_libs})
list(APPEND WD_INSTALL_LIBRARIES QtWebDriver)

if(WD_BUILD_SHARED_LIBS)
  add_library(QtWebDriver_shared INTERFACE)
  add_library(QtWebDriver::QtWebDriver_shared ALIAS QtWebDriver_shared)
  foreach(_lib IN LISTS _wd_umbrella_libs)
    target_link_libraries(QtWebDriver_shared INTERFACE ${_lib}_shared)
  endforeach()
  list(APPEND WD_INSTALL_LIBRARIES QtWebDriver_shared)
endif()

# ---------------------------------------------------------------------------
# Install and package config (find_package(QtWebDriver))
# ---------------------------------------------------------------------------
if(WD_INSTALL)
  include(CMakePackageConfigHelpers)

  set(WD_CMAKE_INSTALL_DIR ${CMAKE_INSTALL_LIBDIR}/cmake/QtWebDriver)

  install(TARGETS ${WD_INSTALL_LIBRARIES}
    EXPORT QtWebDriverTargets
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR})
  if(WD_INSTALL_EXECUTABLES)
    install(TARGETS ${WD_INSTALL_EXECUTABLES}
      RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
      LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
      BUNDLE DESTINATION ${CMAKE_INSTALL_BINDIR})
  endif()
  install(DIRECTORY inc/ DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/qtwebdriver)

  install(EXPORT QtWebDriverTargets
    NAMESPACE QtWebDriver::
    DESTINATION ${WD_CMAKE_INSTALL_DIR})
  # Allows using the build tree directly with find_package()/include().
  export(EXPORT QtWebDriverTargets
    NAMESPACE QtWebDriver::
    FILE ${CMAKE_CURRENT_BINARY_DIR}/QtWebDriverTargets.cmake)

  # Qt components that the exported libraries link against; the config file
  # must find them before it includes the exported targets.
  if(WD_QT_VERSION EQUAL 4)
    set(WD_PACKAGE_QT_COMPONENTS QtCore QtGui QtNetwork QtXml)
    if(TARGET WebDriver_extension_qt_quick)
      list(APPEND WD_PACKAGE_QT_COMPONENTS QtDeclarative)
    endif()
    if(TARGET WebDriver_extension_qt_web)
      list(APPEND WD_PACKAGE_QT_COMPONENTS QtWebKit)
    endif()
  else()
    set(WD_PACKAGE_QT_COMPONENTS Core Gui Widgets Network Concurrent)
    if(TARGET WebDriver_extension_qt_quick)
      list(APPEND WD_PACKAGE_QT_COMPONENTS Qml Quick)
    endif()
    if(TARGET WebDriver_extension_qt_web)
      list(APPEND WD_PACKAGE_QT_COMPONENTS WebKit WebKitWidgets)
    endif()
  endif()

  configure_package_config_file(
    ${CMAKE_CURRENT_SOURCE_DIR}/cmake/QtWebDriverConfig.cmake.in
    ${CMAKE_CURRENT_BINARY_DIR}/QtWebDriverConfig.cmake
    INSTALL_DESTINATION ${WD_CMAKE_INSTALL_DIR})
  write_basic_package_version_file(
    ${CMAKE_CURRENT_BINARY_DIR}/QtWebDriverConfigVersion.cmake
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion)
  install(FILES
    ${CMAKE_CURRENT_BINARY_DIR}/QtWebDriverConfig.cmake
    ${CMAKE_CURRENT_BINARY_DIR}/QtWebDriverConfigVersion.cmake
    DESTINATION ${WD_CMAKE_INSTALL_DIR})
endif()

message(STATUS "QtWebDriver configuration:")
message(STATUS "  Qt version             : ${WD_QT_VERSION_FULL}")
message(STATUS "  WD_CONFIG_QWIDGET_BASE : ${WD_CONFIG_QWIDGET_BASE}")
message(STATUS "  WD_CONFIG_WEBKIT       : ${WD_CONFIG_WEBKIT}")
message(STATUS "  WD_CONFIG_QUICK        : ${WD_CONFIG_QUICK}")
message(STATUS "  WD_CONFIG_PLAYER       : ${WD_CONFIG_PLAYER}")
message(STATUS "  WD_BUILD_MONGOOSE      : ${WD_BUILD_MONGOOSE}")
message(STATUS "  WD_BUILD_SHARED_LIBS   : ${WD_BUILD_SHARED_LIBS}")
message(STATUS "  WD_BUILD_TESTS         : ${WD_BUILD_TESTS}")
message(STATUS "  WD_INSTALL             : ${WD_INSTALL}")
