cmake_minimum_required(VERSION 3.24)
project(BandianPreviewHandler LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_WINDOWS_EXPORT_ALL_SYMBOLS ON)

add_library(BandianPreviewHandler SHARED
  src/Bandian.PreviewHandler/dllmain.cpp
  src/Bandian.PreviewHandler/ComModule.cpp
  src/Bandian.PreviewHandler/PreviewHandler.cpp
  src/Bandian.PreviewHandler/ClassFactory.cpp
)

target_include_directories(BandianPreviewHandler PRIVATE
  src/Bandian.PreviewHandler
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
)

if(MSVC)
  target_compile_options(BandianPreviewHandler PRIVATE /W4 /permissive-)
endif()

install(TARGETS BandianPreviewHandler
  RUNTIME DESTINATION .
  LIBRARY DESTINATION .
  ARCHIVE DESTINATION .
)
