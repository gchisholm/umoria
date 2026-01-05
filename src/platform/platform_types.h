// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// Platform Types
// Shared type definitions used across platform implementations

#pragma once

#include <cstdint>

namespace Platform {

// Control key macro (same as used in original code)
#ifndef CTRL_KEY
#define CTRL_KEY(x) ((x) & 0x1f)
#endif

// Key code constants that match the original game's expectations
namespace Keys {
    constexpr char ESCAPE = 27;
    constexpr char BACKSPACE = 8;
    constexpr char DELETE_KEY = 127;
    constexpr char ENTER = '\r';
    constexpr char NEWLINE = '\n';
    constexpr char SPACE = ' ';
    constexpr char TAB = '\t';

    // Control keys
    constexpr char CTRL_A = CTRL_KEY('A');
    constexpr char CTRL_B = CTRL_KEY('B');
    constexpr char CTRL_C = CTRL_KEY('C');
    constexpr char CTRL_D = CTRL_KEY('D');
    constexpr char CTRL_E = CTRL_KEY('E');
    constexpr char CTRL_F = CTRL_KEY('F');
    constexpr char CTRL_G = CTRL_KEY('G');
    constexpr char CTRL_H = CTRL_KEY('H');
    constexpr char CTRL_I = CTRL_KEY('I');
    constexpr char CTRL_J = CTRL_KEY('J');
    constexpr char CTRL_K = CTRL_KEY('K');
    constexpr char CTRL_L = CTRL_KEY('L');
    constexpr char CTRL_M = CTRL_KEY('M');
    constexpr char CTRL_N = CTRL_KEY('N');
    constexpr char CTRL_O = CTRL_KEY('O');
    constexpr char CTRL_P = CTRL_KEY('P');
    constexpr char CTRL_Q = CTRL_KEY('Q');
    constexpr char CTRL_R = CTRL_KEY('R');
    constexpr char CTRL_S = CTRL_KEY('S');
    constexpr char CTRL_T = CTRL_KEY('T');
    constexpr char CTRL_U = CTRL_KEY('U');
    constexpr char CTRL_V = CTRL_KEY('V');
    constexpr char CTRL_W = CTRL_KEY('W');
    constexpr char CTRL_X = CTRL_KEY('X');
    constexpr char CTRL_Y = CTRL_KEY('Y');
    constexpr char CTRL_Z = CTRL_KEY('Z');
}

// Platform identification
enum class PlatformType {
    Desktop,    // macOS, Linux, Windows with ncurses
    iOS,        // iOS/iPadOS
    Unknown
};

// Get the current platform type
PlatformType getPlatformType();

}  // namespace Platform
