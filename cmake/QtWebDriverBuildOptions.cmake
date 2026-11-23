# Common compile settings (equivalent of wd_build_options.gypi) and the
# wd_add_library() helper.

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS ON) # gnu++17, as in the gyp build
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

add_library(wd_build_options INTERFACE)

if(CMAKE_CXX_COMPILER_ID MATCHES "GNU|Clang")
  target_compile_options(wd_build_options INTERFACE -Wall -W -Wno-unused-parameter)
endif()

target_compile_definitions(wd_build_options INTERFACE QT_NO_OPENGL)

if(CMAKE_SYSTEM_NAME STREQUAL "Android")
  target_compile_definitions(wd_build_options INTERFACE
    ANDROID __STDC_FORMAT_MACROS OS_POSIX _GLIBCXX_PERMIT_BACKWARD_HASH)
elseif(WIN32)
  target_compile_definitions(wd_build_options INTERFACE
    _WIN32 WIN32 OS_WIN NOMINMAX UNICODE _UNICODE _WINSOCKAPI_)
  if(MSVC)
    target_compile_options(wd_build_options INTERFACE /Zc:wchar_t-)
  endif()
elseif(APPLE)
  target_compile_definitions(wd_build_options INTERFACE OS_POSIX)
  set(CMAKE_CXX_VISIBILITY_PRESET hidden)
elseif(UNIX)
  target_compile_definitions(wd_build_options INTERFACE __STDC_FORMAT_MACROS OS_POSIX)
endif()

if(WD_CONFIG_PLAYER)
  target_compile_definitions(wd_build_options INTERFACE WD_ENABLE_PLAYER=1)
endif()
if(WD_CONFIG_ONE_KEYRELEASE)
  target_compile_definitions(wd_build_options INTERFACE WD_ENABLE_ONE_KEYRELEASE=1)
endif()

set(WD_INSTALL_TARGETS "")

# wd_add_library(<name> SOURCES <src>... [DEPENDS <wd_lib>...])
#
# Compiles the sources once into <name>_objects and creates:
#   <name>         static library (lib<name>.a), like the gyp static_library target
#   <name>_shared  shared library (lib<name>.so) when WD_BUILD_SHARED_LIBS is ON
#
# DEPENDS lists other wd_add_library() libraries; the static variant links the
# static ones and the shared variant links the shared ones.
# Compile settings/usage requirements should be added to <name>_objects.
function(wd_add_library name)
  cmake_parse_arguments(ARG "" "" "SOURCES;DEPENDS" ${ARGN})

  add_library(${name}_objects OBJECT ${ARG_SOURCES})
  target_link_libraries(${name}_objects PUBLIC wd_build_options)

  add_library(${name} STATIC)
  target_link_libraries(${name} PUBLIC ${name}_objects ${ARG_DEPENDS})
  set(_installed ${name})

  if(WD_BUILD_SHARED_LIBS)
    add_library(${name}_shared SHARED)
    set(_shared_deps)
    foreach(_dep IN LISTS ARG_DEPENDS)
      list(APPEND _shared_deps ${_dep}_shared)
    endforeach()
    target_link_libraries(${name}_shared PUBLIC ${name}_objects ${_shared_deps})
    set_target_properties(${name}_shared PROPERTIES OUTPUT_NAME ${name})
    list(APPEND _installed ${name}_shared)
  endif()

  set(WD_INSTALL_TARGETS ${WD_INSTALL_TARGETS} ${_installed} PARENT_SCOPE)
endfunction()
