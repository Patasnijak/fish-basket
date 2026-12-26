cmake_minimum_required(VERSION 3.20)
project(FishScale VERSION 1.3.0 LANGUAGES CXX)

# Static C++ runtime: the .asi needs no Visual C++ redistributable.
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

add_library(fish_scale MODULE src/plugin.cpp)
target_include_directories(fish_scale PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}/third_party/vise")
target_compile_features(fish_scale PRIVATE cxx_std_20)

if(WIN32)
    set(_suffix ".asi")
else()
    set(_suffix ".so")
    target_link_libraries(fish_scale PRIVATE ${CMAKE_DL_LIBS})
endif()

set_target_properties(fish_scale PROPERTIES
    CXX_EXTENSIONS OFF
    PREFIX ""
    OUTPUT_NAME "Patasnijak_FishScale"
    SUFFIX "${_suffix}"
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/out"
    LIBRARY_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_SOURCE_DIR}/out"
    LIBRARY_OUTPUT_DIRECTORY_DEBUG "${CMAKE_CURRENT_SOURCE_DIR}/out"
)

if(MSVC)
    target_compile_options(fish_scale PRIVATE /W4 /permissive- /utf-8)
else()
    target_compile_options(fish_scale PRIVATE -Wall -Wextra -Wpedantic)
endif()
