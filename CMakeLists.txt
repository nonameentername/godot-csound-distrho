cmake_minimum_required(VERSION 3.15)

set(CMAKE_OSX_DEPLOYMENT_TARGET "11.0" CACHE STRING "" FORCE)

project(godot-csound-distrho VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_VISIBILITY_PRESET hidden)
set(CMAKE_VISIBILITY_INLINES_HIDDEN TRUE)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release CACHE STRING "Build type" FORCE)
endif()

add_library(csound_distrho_provider SHARED
    src/godot_pck_reader.cpp
    src/csound_distrho_pck_provider.cpp
)

target_include_directories(csound_distrho_provider PRIVATE
    include
    src
)

if(WIN32 OR MINGW)
    set_target_properties(csound_distrho_provider PROPERTIES
        PREFIX ""
        OUTPUT_NAME "csound_distrho_provider"
    )
    if(MINGW)
        target_link_options(csound_distrho_provider PRIVATE
            -static-libgcc
            -static-libstdc++
            -Wl,-Bstatic -lwinpthread -Wl,-Bdynamic
        )
    endif()
else()
    set_target_properties(csound_distrho_provider PROPERTIES
        OUTPUT_NAME "csound_distrho_provider"
    )
endif()

set_target_properties(csound_distrho_provider PROPERTIES
    LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/bin"
    ARCHIVE_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/lib"
)
