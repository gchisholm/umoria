// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// Platform Abstraction Layer
// This header defines the interface for platform-specific functionality,
// allowing the game to run on different platforms (desktop with ncurses, iOS, etc.)

#pragma once

#include <cstdint>
#include <string>
#include <functional>

namespace Platform {

// Screen dimensions - classic terminal size
constexpr int SCREEN_WIDTH = 80;
constexpr int SCREEN_HEIGHT = 24;

// Color indices (CGA-compatible palette)
enum Color : uint8_t {
    COLOR_BLACK = 0,
    COLOR_BLUE = 1,
    COLOR_GREEN = 2,
    COLOR_CYAN = 3,
    COLOR_RED = 4,
    COLOR_MAGENTA = 5,
    COLOR_BROWN = 6,
    COLOR_LIGHT_GRAY = 7,
    COLOR_DARK_GRAY = 8,
    COLOR_LIGHT_BLUE = 9,
    COLOR_LIGHT_GREEN = 10,
    COLOR_LIGHT_CYAN = 11,
    COLOR_LIGHT_RED = 12,
    COLOR_LIGHT_MAGENTA = 13,
    COLOR_YELLOW = 14,
    COLOR_WHITE = 15
};

// Default colors for terminal display
constexpr uint8_t DEFAULT_FG = COLOR_LIGHT_GRAY;
constexpr uint8_t DEFAULT_BG = COLOR_BLACK;

// Represents a single character cell on screen
struct ScreenCell {
    char character;
    uint8_t foreground;
    uint8_t background;
    bool bold;

    ScreenCell() : character(' '), foreground(DEFAULT_FG), background(DEFAULT_BG), bold(false) {}
    ScreenCell(char ch, uint8_t fg = DEFAULT_FG, uint8_t bg = DEFAULT_BG, bool b = false)
        : character(ch), foreground(fg), background(bg), bold(b) {}
};

// Screen buffer for batch rendering
struct ScreenBuffer {
    int width;
    int height;
    ScreenCell* cells;

    ScreenBuffer() : width(0), height(0), cells(nullptr) {}
    ScreenBuffer(int w, int h) : width(w), height(h), cells(new ScreenCell[w * h]) {}
    ~ScreenBuffer() { delete[] cells; }

    ScreenCell& at(int x, int y) { return cells[y * width + x]; }
    const ScreenCell& at(int x, int y) const { return cells[y * width + x]; }
};

// Cursor position
struct CursorPos {
    int x;
    int y;

    CursorPos() : x(0), y(0) {}
    CursorPos(int px, int py) : x(px), y(py) {}
};

// ============================================================================
// Platform Lifecycle
// ============================================================================

// Initialize the platform subsystem
// Returns true on success, false on failure
bool initialize();

// Shutdown the platform subsystem and restore terminal state
void shutdown();

// Check if the platform is currently initialized
bool isInitialized();

// ============================================================================
// Display Functions
// ============================================================================

// Clear the entire screen
void clearScreen();

// Clear from the given position to end of line
void clearToEndOfLine(int x, int y);

// Clear from the given row to bottom of screen
void clearToBottom(int row);

// Put a single character at position (x, y)
void putChar(int x, int y, char ch);

// Put a single character with color attributes at position (x, y)
void putCharWithColor(int x, int y, char ch, uint8_t fg, uint8_t bg = DEFAULT_BG);

// Put a string starting at position (x, y)
void putString(int x, int y, const char* str);

// Put a string with color attributes starting at position (x, y)
void putStringWithColor(int x, int y, const char* str, uint8_t fg, uint8_t bg = DEFAULT_BG);

// Move the cursor to position (x, y)
void moveCursor(int x, int y);

// Get current cursor position
CursorPos getCursorPosition();

// Refresh the display (flush buffered output to screen)
void refresh();

// Save the current screen contents
void saveScreen();

// Restore previously saved screen contents
void restoreScreen();

// Get screen dimensions
int getScreenWidth();
int getScreenHeight();

// ============================================================================
// Input Functions
// ============================================================================

// Special key codes
constexpr int KEY_ESCAPE = 27;
constexpr int KEY_BACKSPACE = 127;
constexpr int KEY_DELETE = 127;
constexpr int KEY_ENTER = 13;
constexpr int KEY_NEWLINE = 10;

// Get a single character input (blocking)
// Returns the character code, or -1 on EOF/error
int getKeyInput();

// Check if a key is available without blocking
// microseconds: timeout in microseconds (0 = no wait)
// Returns true if a key is available
bool checkKeyAvailable(int microseconds = 0);

// Flush any pending input
void flushInput();

// ============================================================================
// Audio Functions
// ============================================================================

// Initialize the audio subsystem
bool initializeAudio();

// Shutdown the audio subsystem
void shutdownAudio();

// Play a named sound effect
void playSound(const std::string& soundName);

// Play a sound with specified volume (0.0 to 1.0)
void playSoundWithVolume(const std::string& soundName, float volume);

// Stop all currently playing sounds
void stopAllSounds();

// Play the terminal bell/beep sound
void playBeep();

// ============================================================================
// File System Functions
// ============================================================================

// Get the path to the application's documents directory
// On desktop: current directory or home directory
// On iOS: app's Documents folder
std::string getDocumentsPath();

// Get the full path for a save game file
std::string getSaveFilePath(const std::string& filename);

// Get the full path for a game data file
std::string getDataFilePath(const std::string& filename);

// Get the full path for the scores file
std::string getScoresFilePath();

// Expand tilde (~) in file paths (Unix-like systems)
// On iOS: returns the path unchanged
std::string expandPath(const std::string& path);

// Check if a file exists
bool fileExists(const std::string& path);

// ============================================================================
// System Functions
// ============================================================================

// Get the default player name from the system
std::string getDefaultPlayerName();

// Get current Unix timestamp
int64_t getCurrentTime();

// ============================================================================
// iOS-Specific Callbacks (no-op on desktop)
// ============================================================================

// Callback types for iOS integration
using RenderCallback = std::function<void(const ScreenBuffer&)>;
using InputRequestCallback = std::function<void()>;

// Set callback for when screen needs to be rendered (iOS)
void setRenderCallback(RenderCallback callback);

// Set callback for when game is waiting for input (iOS)
void setInputRequestCallback(InputRequestCallback callback);

// Inject a key input from the iOS UI layer
void injectKeyInput(int key);

// Check if running on iOS
bool isIOSPlatform();

}  // namespace Platform
