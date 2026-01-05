# Copyright (c) 1981-86 Robert A. Koeneke
# Copyright (c) 1987-94 James E. Wilson
#
# SPDX-License-Identifier: GPL-3.0-or-later

# CMakeLists.txt for Umoria iOS build
# Use with: cmake -G Xcode -DCMAKE_SYSTEM_NAME=iOS ..

cmake_minimum_required(VERSION 3.21)

# Project configuration
project(UmoriaApp LANGUAGES C CXX OBJC OBJCXX Swift)

# iOS deployment target
set(CMAKE_OSX_DEPLOYMENT_TARGET "14.0")
set(CMAKE_XCODE_ATTRIBUTE_IPHONEOS_DEPLOYMENT_TARGET "14.0")

# C++ standard
set(CMAKE_CXX_STANDARD 14)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Platform definition
add_definitions(-DPLATFORM_IOS=1)

# Source directories
set(UMORIA_SRC_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../src")
set(IOS_APP_DIR "${CMAKE_CURRENT_SOURCE_DIR}/UmoriaApp")

# Collect C++ game engine sources
file(GLOB_RECURSE UMORIA_SOURCES
    "${UMORIA_SRC_DIR}/*.cpp"
    "${UMORIA_SRC_DIR}/*.h"
)

# Exclude desktop-specific files
list(FILTER UMORIA_SOURCES EXCLUDE REGEX ".*main\\.cpp$")
list(FILTER UMORIA_SOURCES EXCLUDE REGEX ".*platform_ncurses\\.cpp$")

# Collect iOS app sources
set(IOS_SWIFT_SOURCES
    "${IOS_APP_DIR}/App/UmoriaApp.swift"
    "${IOS_APP_DIR}/Rendering/RetroTerminalView.swift"
    "${IOS_APP_DIR}/Input/ControlPanelView.swift"
    "${IOS_APP_DIR}/Bridge/GameEngine.swift"
)

set(IOS_OBJCXX_SOURCES
    "${IOS_APP_DIR}/Bridge/UmoriaBridge.mm"
)

set(IOS_HEADERS
    "${IOS_APP_DIR}/Bridge/UmoriaBridge.h"
    "${IOS_APP_DIR}/UmoriaApp-Bridging-Header.h"
)

# Create static library for game engine
add_library(umoria_core STATIC ${UMORIA_SOURCES})
target_include_directories(umoria_core PUBLIC
    "${UMORIA_SRC_DIR}"
    "${UMORIA_SRC_DIR}/platform"
)
target_compile_definitions(umoria_core PUBLIC PLATFORM_IOS=1)

# Create iOS app target
add_executable(UmoriaApp MACOSX_BUNDLE
    ${IOS_SWIFT_SOURCES}
    ${IOS_OBJCXX_SOURCES}
    ${IOS_HEADERS}
)

# Link game engine library
target_link_libraries(UmoriaApp PRIVATE umoria_core)

# Include directories for the app
target_include_directories(UmoriaApp PRIVATE
    "${UMORIA_SRC_DIR}"
    "${UMORIA_SRC_DIR}/platform"
    "${IOS_APP_DIR}"
    "${IOS_APP_DIR}/Bridge"
)

# Swift bridging header
set_target_properties(UmoriaApp PROPERTIES
    XCODE_ATTRIBUTE_SWIFT_OBJC_BRIDGING_HEADER "${IOS_APP_DIR}/UmoriaApp-Bridging-Header.h"
)

# App bundle properties
set_target_properties(UmoriaApp PROPERTIES
    MACOSX_BUNDLE TRUE
    MACOSX_BUNDLE_INFO_PLIST "${IOS_APP_DIR}/Resources/Info.plist"
    XCODE_ATTRIBUTE_PRODUCT_BUNDLE_IDENTIFIER "com.umoria.UmoriaApp"
    XCODE_ATTRIBUTE_INFOPLIST_KEY_UILaunchScreen_Generation YES
    XCODE_ATTRIBUTE_ASSETCATALOG_COMPILER_APPICON_NAME "AppIcon"
    XCODE_ATTRIBUTE_CODE_SIGN_STYLE "Automatic"
    XCODE_ATTRIBUTE_ENABLE_BITCODE NO
)

# iOS-specific frameworks
find_library(UIKIT_FRAMEWORK UIKit)
find_library(FOUNDATION_FRAMEWORK Foundation)
find_library(AVFOUNDATION_FRAMEWORK AVFoundation)
find_library(SWIFTUI_FRAMEWORK SwiftUI)

target_link_libraries(UmoriaApp PRIVATE
    ${UIKIT_FRAMEWORK}
    ${FOUNDATION_FRAMEWORK}
    ${AVFOUNDATION_FRAMEWORK}
)

# Copy data files to app bundle
set(DATA_FILES
    "${CMAKE_CURRENT_SOURCE_DIR}/../data/splash.hlp"
    "${CMAKE_CURRENT_SOURCE_DIR}/../data/versions.hlp"
    "${CMAKE_CURRENT_SOURCE_DIR}/../data/welcome.hlp"
    "${CMAKE_CURRENT_SOURCE_DIR}/../data/origcmds.hlp"
    "${CMAKE_CURRENT_SOURCE_DIR}/../data/owizcmds.hlp"
    "${CMAKE_CURRENT_SOURCE_DIR}/../data/roglcmds.hlp"
    "${CMAKE_CURRENT_SOURCE_DIR}/../data/rwizcmds.hlp"
    "${CMAKE_CURRENT_SOURCE_DIR}/../data/death.hlp"
)

foreach(DATA_FILE ${DATA_FILES})
    get_filename_component(FILE_NAME ${DATA_FILE} NAME)
    add_custom_command(TARGET UmoriaApp POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${DATA_FILE}"
            "$<TARGET_BUNDLE_DIR:UmoriaApp>/${FILE_NAME}"
    )
endforeach()

# Set default scheme for Xcode
set_property(DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR} PROPERTY VS_STARTUP_PROJECT UmoriaApp)
