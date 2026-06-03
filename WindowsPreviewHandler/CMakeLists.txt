cmake_minimum_required(VERSION 3.24)
project(BandianPreviewHandler LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_WINDOWS_EXPORT_ALL_SYMBOLS ON)

if(NOT WIN32)
  message(FATAL_ERROR "BandianPreviewHandler must be built on Windows.")
endif()

if(NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
  message(FATAL_ERROR "BandianPreviewHandler currently vendors WebView2 only for x64 builds.")
endif()

if(DEFINED ENV{BANDIAN_WEBVIEW2_SDK_ROOT} AND NOT "$ENV{BANDIAN_WEBVIEW2_SDK_ROOT}" STREQUAL "")
  set(WEBVIEW2_SDK_ROOT "$ENV{BANDIAN_WEBVIEW2_SDK_ROOT}")
else()
  set(WEBVIEW2_SDK_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/../Vendor/WebView2Sdk")
endif()
set(WEBVIEW2_INCLUDE_DIR "${WEBVIEW2_SDK_ROOT}/include")
set(WEBVIEW2_LOADER_LIB "${WEBVIEW2_SDK_ROOT}/lib/x64/WebView2Loader.dll.lib")
set(WEBVIEW2_LOADER_DLL "${WEBVIEW2_SDK_ROOT}/bin/x64/WebView2Loader.dll")

if(NOT EXISTS "${WEBVIEW2_INCLUDE_DIR}/WebView2.h")
  message(FATAL_ERROR "Missing vendored WebView2 headers under ${WEBVIEW2_INCLUDE_DIR}.")
endif()

if(NOT EXISTS "${WEBVIEW2_LOADER_LIB}")
  message(FATAL_ERROR "Missing vendored WebView2 import library at ${WEBVIEW2_LOADER_LIB}.")
endif()

if(NOT EXISTS "${WEBVIEW2_LOADER_DLL}")
  message(FATAL_ERROR "Missing vendored WebView2 loader DLL at ${WEBVIEW2_LOADER_DLL}.")
endif()

add_library(BandianPreviewHandler SHARED
  src/Bandian.PreviewHandler/dllmain.cpp
  src/Bandian.PreviewHandler/ComModule.cpp
  src/Bandian.PreviewHandler/Diagnostics.cpp
  src/Bandian.PreviewHandler/PreviewHandler.cpp
  src/Bandian.PreviewHandler/ClassFactory.cpp
  src/Bandian.PreviewHandler/PreviewAssetResolver.cpp
  src/Bandian.PreviewHandler/WebViewPreviewHost.cpp
)

target_include_directories(BandianPreviewHandler PRIVATE
  src/Bandian.PreviewHandler
  "${WEBVIEW2_INCLUDE_DIR}"
)

target_compile_definitions(BandianPreviewHandler PRIVATE
  UNICODE
  _UNICODE
  NOMINMAX
  WIN32_LEAN_AND_MEAN
)

target_link_libraries(BandianPreviewHandler PRIVATE
  ole32
  uuid
  user32
  gdi32
  shell32
  "${WEBVIEW2_LOADER_LIB}"
)

if(MSVC)
  target_compile_options(BandianPreviewHandler PRIVATE /W4 /permissive-)
endif()

add_custom_command(TARGET BandianPreviewHandler POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_directory
    "${CMAKE_CURRENT_SOURCE_DIR}/web"
    "$<TARGET_FILE_DIR:BandianPreviewHandler>/web"
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "${WEBVIEW2_LOADER_DLL}"
    "$<TARGET_FILE_DIR:BandianPreviewHandler>/WebView2Loader.dll"
)

install(TARGETS BandianPreviewHandler
  RUNTIME DESTINATION .
  LIBRARY DESTINATION .
  ARCHIVE DESTINATION .
)

install(FILES "${WEBVIEW2_LOADER_DLL}" DESTINATION .)
install(DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/web" DESTINATION .)
