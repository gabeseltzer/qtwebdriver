# CMake build for QtWebDriver.
#
# This mirrors the gyp build (wd.gyp and friends), which is kept for
# compatibility. Target names and output library names match the gyp ones:
#
#   gyp file          CMake file                    targets
#   base.gyp          cmake/chromium_base.cmake     chromium_base[_shared]
#   wd_core.gyp       cmake/wd_core.cmake           WebDriver_core[_shared]
#   wd_ext_qt.gyp     cmake/wd_ext_qt.cmake         WebDriver_extension_qt_*[_shared]
#   wd_test.gyp       cmake/wd_test.cmake           test_widgets, test_WD_hybrid*, ...
#
# Typical usage:
#   cmake -S . -B out/cmake -DCMAKE_PREFIX_PATH=/opt/Qt/6.8.8/gcc_64
#   cmake --build out/cmake -j
#   cmake --install out/cmake --prefix out/dist

cmake_minimum_required(VERSION 3.16)

project(QtWebDriver VERSION 1.3.3 LANGUAGES C CXX)

if(APPLE)
  enable_language(OBJCXX)
endif()

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/cmake")

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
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
option(WD_BUILD_TESTS "Build the WebDriver test executables (desktop) / test libraries (Android)" ON)

if(CMAKE_SYSTEM_NAME STREQUAL "Linux")
  set(_wd_shared_default ON)
else()
  set(_wd_shared_default OFF)
endif()
option(WD_BUILD_SHARED_LIBS "Additionally build shared variants of the libraries (Linux only in the gyp build)"
       ${_wd_shared_default})

if(WD_BUILD_SHARED_LIBS AND WIN32)
  message(FATAL_ERROR "WD_BUILD_SHARED_LIBS is not supported on Windows (symbols are not exported).")
endif()

include(QtWebDriverQt)
include(QtWebDriverBuildOptions)

# Output layout similar to the gyp "dist" directory.
set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/libs")
set(CMAKE_LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/libs")
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin")

# ---------------------------------------------------------------------------
# Generated version file (replaces the generate_wdversion.py step of build.sh)
# ---------------------------------------------------------------------------
find_package(Python3 REQUIRED COMPONENTS Interpreter)
set(WD_VERSION_FILE "${CMAKE_BINARY_DIR}/generated/webdriver_version.cc")
add_custom_target(wd_version
  COMMAND Python3::Interpreter "${CMAKE_CURRENT_SOURCE_DIR}/generate_wdversion.py" "${WD_VERSION_FILE}"
  BYPRODUCTS "${WD_VERSION_FILE}"
  WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}"
  COMMENT "Generating webdriver_version.cc"
  VERBATIM)

# ---------------------------------------------------------------------------
# Targets
# ---------------------------------------------------------------------------
include(chromium_base)
include(wd_core)
include(wd_ext_qt)
if(WD_BUILD_TESTS)
  include(wd_test)
endif()

# ---------------------------------------------------------------------------
# Install (equivalent of the dist/ layout produced by build.sh)
# ---------------------------------------------------------------------------
include(GNUInstallDirs)
install(TARGETS ${WD_INSTALL_TARGETS}
  RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
  LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
  ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}
  BUNDLE DESTINATION ${CMAKE_INSTALL_BINDIR})
install(DIRECTORY inc/ DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/qtwebdriver)

message(STATUS "QtWebDriver configuration:")
message(STATUS "  Qt version             : ${WD_QT_VERSION_FULL}")
message(STATUS "  WD_CONFIG_QWIDGET_BASE : ${WD_CONFIG_QWIDGET_BASE}")
message(STATUS "  WD_CONFIG_WEBKIT       : ${WD_CONFIG_WEBKIT}")
message(STATUS "  WD_CONFIG_QUICK        : ${WD_CONFIG_QUICK}")
message(STATUS "  WD_CONFIG_PLAYER       : ${WD_CONFIG_PLAYER}")
message(STATUS "  WD_BUILD_MONGOOSE      : ${WD_BUILD_MONGOOSE}")
message(STATUS "  WD_BUILD_SHARED_LIBS   : ${WD_BUILD_SHARED_LIBS}")
message(STATUS "  WD_BUILD_TESTS         : ${WD_BUILD_TESTS}")
