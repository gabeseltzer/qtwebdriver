# Common compile settings (equivalent of wd_build_options.gypi) and the
# wd_add_library() helper.

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS ON) # gnu++17, as in the gyp build
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

# Definitions that are part of the public interface: the QtWebDriver headers
# depend on them, so they are propagated to everything that links the libraries.
set(WD_PUBLIC_DEFINITIONS QT_NO_OPENGL)
if(CMAKE_SYSTEM_NAME STREQUAL "Android")
  list(APPEND WD_PUBLIC_DEFINITIONS ANDROID __STDC_FORMAT_MACROS OS_POSIX _GLIBCXX_PERMIT_BACKWARD_HASH)
elseif(WIN32)
  list(APPEND WD_PUBLIC_DEFINITIONS _WIN32 WIN32 OS_WIN NOMINMAX UNICODE _UNICODE _WINSOCKAPI_)
elseif(APPLE)
  list(APPEND WD_PUBLIC_DEFINITIONS OS_POSIX)
  set(CMAKE_CXX_VISIBILITY_PRESET hidden)
elseif(UNIX)
  list(APPEND WD_PUBLIC_DEFINITIONS __STDC_FORMAT_MACROS OS_POSIX)
endif()
if(WD_CONFIG_PLAYER)
  list(APPEND WD_PUBLIC_DEFINITIONS WD_ENABLE_PLAYER=1)
endif()
if(WD_CONFIG_ONE_KEYRELEASE)
  list(APPEND WD_PUBLIC_DEFINITIONS WD_ENABLE_ONE_KEYRELEASE=1)
endif()

# Internal (never exported) settings for everything built by this project:
# warnings and the public definitions, for targets that do not link the
# QtWebDriver libraries (e.g. test_widgets).
add_library(wd_build_options INTERFACE)
target_compile_definitions(wd_build_options INTERFACE ${WD_PUBLIC_DEFINITIONS})
if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(wd_build_options INTERFACE -Wall -W -Wno-unused-parameter)
endif()
if(MSVC)
  target_compile_options(wd_build_options INTERFACE /Zc:wchar_t-)
endif()

set(WD_INSTALL_LIBRARIES "")
set(WD_INSTALL_EXECUTABLES "")

# wd_add_library(<name>
#                SOURCES <src>...
#                [DEPENDS <wd_lib>...]          other wd_add_library() libraries
#                [LIBS <lib>...]                external libraries (Qt, system, ...)
#                [PRIVATE_INCLUDES <dir>...])
#
# Compiles the sources once into <name>_objects and creates:
#   <name>         static library (lib<name>.a), like the gyp static_library target
#   <name>_shared  shared library (lib<name>.so) when WD_BUILD_SHARED_LIBS is ON
# plus the QtWebDriver::<name> / QtWebDriver::<name>_shared alias targets.
#
# The static variant links the static DEPENDS and the shared variant links the
# shared ones. All usage requirements live on the final libraries, so they can
# be exported in the installed package.
function(wd_add_library name)
  cmake_parse_arguments(ARG "" "" "SOURCES;DEPENDS;LIBS;PRIVATE_INCLUDES" ${ARGN})

  set(_inc ${CMAKE_CURRENT_SOURCE_DIR}/inc)
  set(_src ${CMAKE_CURRENT_SOURCE_DIR}/src)

  add_library(${name}_objects OBJECT ${ARG_SOURCES})
  target_include_directories(${name}_objects PRIVATE ${_inc} ${_src} ${ARG_PRIVATE_INCLUDES})
  target_link_libraries(${name}_objects PRIVATE wd_build_options ${ARG_LIBS} ${ARG_DEPENDS})

  set(_variants "")
  set(_variant_types STATIC)
  if(WD_BUILD_SHARED_LIBS)
    list(APPEND _variant_types SHARED)
  endif()

  foreach(_type IN LISTS _variant_types)
    if(_type STREQUAL "SHARED")
      set(_target ${name}_shared)
      set(_dep_suffix _shared)
    else()
      set(_target ${name})
      set(_dep_suffix "")
    endif()

    set(_deps)
    foreach(_dep IN LISTS ARG_DEPENDS)
      list(APPEND _deps ${_dep}${_dep_suffix})
    endforeach()

    add_library(${_target} ${_type} $<TARGET_OBJECTS:${name}_objects>)
    add_library(QtWebDriver::${_target} ALIAS ${_target})
    target_include_directories(${_target} PUBLIC
      $<BUILD_INTERFACE:${_inc}>
      $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}/qtwebdriver>)
    target_compile_definitions(${_target} PUBLIC ${WD_PUBLIC_DEFINITIONS})
    target_compile_features(${_target} PUBLIC cxx_std_17)
    target_link_libraries(${_target} PUBLIC ${_deps} ${ARG_LIBS})
    if(_type STREQUAL "SHARED")
      set_target_properties(${_target} PROPERTIES OUTPUT_NAME ${name})
      if(UNIX AND NOT APPLE)
        # Installed shared libraries must find each other and the Qt libraries
        # they link against without relying on the consumer's RUNPATH.
        set_target_properties(${_target} PROPERTIES
          INSTALL_RPATH "$ORIGIN"
          INSTALL_RPATH_USE_LINK_PATH ON)
      endif()
    endif()
    list(APPEND _variants ${_target})
  endforeach()

  set(WD_INSTALL_LIBRARIES ${WD_INSTALL_LIBRARIES} ${_variants} PARENT_SCOPE)
endfunction()
