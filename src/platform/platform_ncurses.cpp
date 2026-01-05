// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// Platform implementation for desktop systems using ncurses
// This maintains compatibility with the original terminal-based game

#ifndef PLATFORM_IOS

#include "platform.h"
#include "platform_types.h"

#include <cstdlib>
#include <cstring>
#include <cstdio>

// Include ncurses based on platform
#ifdef _WIN32
    #undef KEY_EVENT
    #ifdef _MSVC_LANG
        #undef MOUSE_MOVED
        #include <curses.h>
    #else
        #include <ncurses/ncurses.h>
    #endif
    #include <windows.h>
#elif __NetBSD__
    #include <curses.h>
#else
    #include <ncurses.h>
#endif

// POSIX headers for non-Windows systems
#ifndef _WIN32
    #include <unistd.h>
    #include <pwd.h>
    #include <sys/select.h>
    #include <sys/time.h>
    #include <fcntl.h>
#endif

#include <ctime>

namespace Platform {

// Static state
static bool s_initialized = false;
static WINDOW* s_saveScreen = nullptr;
static CursorPos s_cursorPos;

// Callbacks (no-op on desktop, used for iOS)
static RenderCallback s_renderCallback = nullptr;
static InputRequestCallback s_inputRequestCallback = nullptr;

// ============================================================================
// Platform Type
// ============================================================================

PlatformType getPlatformType() {
    return PlatformType::Desktop;
}

bool isIOSPlatform() {
    return false;
}

// ============================================================================
// Platform Lifecycle
// ============================================================================

bool initialize() {
    if (s_initialized) {
        return true;
    }

    initscr();

    // Check we have enough screen
    if (LINES < SCREEN_HEIGHT || COLS < SCREEN_WIDTH) {
        endwin();
        printf("Screen too small for moria. Need at least %dx%d.\n", SCREEN_WIDTH, SCREEN_HEIGHT);
        return false;
    }

    // Create save screen window
    s_saveScreen = newwin(0, 0, 0, 0);
    if (s_saveScreen == nullptr) {
        endwin();
        printf("Out of memory in starting up curses.\n");
        return false;
    }

    // Set up terminal mode
    raw();                      // Disable control characters
    noecho();                   // Don't echo typed characters
    nonl();                     // Disable newline translation
    keypad(stdscr, false);      // Disable keypad (we handle it ourselves)

#ifdef __APPLE__
    set_escdelay(50);           // Reduce ESC key delay on macOS
#endif

    clear();
    refresh();

    s_initialized = true;
    return true;
}

void shutdown() {
    if (!s_initialized) {
        return;
    }

    refresh();

    // Move cursor to bottom
    int y = 0, x = 0;
    getyx(stdscr, y, x);
    mvcur(y, x, LINES - 1, 0);

    endwin();
    fflush(stdout);

    if (s_saveScreen != nullptr) {
        delwin(s_saveScreen);
        s_saveScreen = nullptr;
    }

    s_initialized = false;
}

bool isInitialized() {
    return s_initialized;
}

// ============================================================================
// Display Functions
// ============================================================================

void clearScreen() {
    clear();
}

void clearToEndOfLine(int x, int y) {
    move(y, x);
    clrtoeol();
}

void clearToBottom(int row) {
    move(row, 0);
    clrtobot();
}

void putChar(int x, int y, char ch) {
    mvaddch(y, x, ch);
}

void putCharWithColor(int x, int y, char ch, uint8_t fg, uint8_t bg) {
    // ncurses basic implementation - colors would need color pair setup
    // For now, just output the character (color support can be enhanced)
    mvaddch(y, x, ch);
}

void putString(int x, int y, const char* str) {
    if (str == nullptr) return;

    // Truncate if string would go past screen edge
    int maxLen = SCREEN_WIDTH - x;
    if (maxLen <= 0) return;

    char buffer[SCREEN_WIDTH + 1];
    strncpy(buffer, str, maxLen);
    buffer[maxLen] = '\0';

    mvaddstr(y, x, buffer);
}

void putStringWithColor(int x, int y, const char* str, uint8_t fg, uint8_t bg) {
    // ncurses basic implementation - just output without color for now
    putString(x, y, str);
}

void moveCursor(int x, int y) {
    move(y, x);
    s_cursorPos.x = x;
    s_cursorPos.y = y;
}

CursorPos getCursorPosition() {
    int y, x;
    getyx(stdscr, y, x);
    return CursorPos(x, y);
}

void refresh() {
    ::refresh();
}

void saveScreen() {
    if (s_saveScreen != nullptr) {
        overwrite(stdscr, s_saveScreen);
    }
}

void restoreScreen() {
    if (s_saveScreen != nullptr) {
        overwrite(s_saveScreen, stdscr);
        touchwin(stdscr);
    }
}

int getScreenWidth() {
    return COLS;
}

int getScreenHeight() {
    return LINES;
}

// ============================================================================
// Input Functions
// ============================================================================

int getKeyInput() {
    refresh();

    while (true) {
        int ch = getch();

        if (ch == EOF) {
            return -1;
        }

        // Handle Ctrl+R for screen refresh (consumed silently)
        if (ch == CTRL_KEY('R')) {
            wrefresh(curscr);
            raw();
            noecho();
            nonl();
            keypad(stdscr, false);
            continue;
        }

        return ch;
    }
}

bool checkKeyAvailable(int microseconds) {
#ifdef _WIN32
    // Windows: use timeout-based getch
    timeout(microseconds / 1000);  // Convert to milliseconds
    int result = getch();
    timeout(-1);  // Reset to blocking
    if (result > 0) {
        ungetch(result);  // Put it back
        return true;
    }
    return false;
#else
    // Unix: use select
    struct timeval tv;
    fd_set fds;

    tv.tv_sec = 0;
    tv.tv_usec = microseconds;

    FD_ZERO(&fds);
    FD_SET(STDIN_FILENO, &fds);

    if (select(1, &fds, nullptr, nullptr, &tv) == 1) {
        int ch = getch();
        if (ch == -1) {
            return false;
        }
        ungetch(ch);  // Put it back
        return true;
    }
    return false;
#endif
}

void flushInput() {
    while (checkKeyAvailable(0)) {
        getch();  // Consume and discard
    }
}

// ============================================================================
// Audio Functions
// ============================================================================

bool initializeAudio() {
    // Desktop: no audio initialization needed
    return true;
}

void shutdownAudio() {
    // Desktop: no audio cleanup needed
}

void playSound(const std::string& soundName) {
    // Desktop: optional sound support - currently silent
    // Could be extended to use SDL_mixer or similar
    (void)soundName;
}

void playSoundWithVolume(const std::string& soundName, float volume) {
    // Desktop: optional sound support - currently silent
    (void)soundName;
    (void)volume;
}

void stopAllSounds() {
    // Desktop: no-op
}

void playBeep() {
    refresh();
    write(1, "\007", 1);  // ASCII bell
}

// ============================================================================
// File System Functions
// ============================================================================

std::string getDocumentsPath() {
#ifdef _WIN32
    // On Windows, use current directory
    return ".";
#else
    // On Unix, use home directory
    const char* home = getenv("HOME");
    if (home != nullptr) {
        return std::string(home);
    }

    struct passwd* pw = getpwuid(getuid());
    if (pw != nullptr) {
        return std::string(pw->pw_dir);
    }

    return ".";
#endif
}

std::string getSaveFilePath(const std::string& filename) {
    // For desktop, save files are in current directory or as specified
    if (filename.empty()) {
        return "game.sav";
    }
    return filename;
}

std::string getDataFilePath(const std::string& filename) {
    // Data files are in the data subdirectory
    return "data/" + filename;
}

std::string getScoresFilePath() {
    return "scores.dat";
}

std::string expandPath(const std::string& path) {
#ifdef _WIN32
    return path;  // No tilde expansion on Windows
#else
    if (path.empty() || path[0] != '~') {
        return path;
    }

    std::string expanded;
    size_t slashPos = path.find('/');
    std::string userPart = (slashPos == std::string::npos) ? path.substr(1) : path.substr(1, slashPos - 1);
    std::string restPart = (slashPos == std::string::npos) ? "" : path.substr(slashPos);

    struct passwd* pw = nullptr;

    if (userPart.empty()) {
        // ~/ - current user's home
        const char* login = getlogin();
        if (login != nullptr) {
            pw = getpwnam(login);
        }
        if (pw == nullptr) {
            pw = getpwuid(getuid());
        }
    } else {
        // ~user/ - specific user's home
        pw = getpwnam(userPart.c_str());
    }

    if (pw != nullptr) {
        expanded = std::string(pw->pw_dir) + restPart;
    } else {
        expanded = path;  // Return unchanged if we can't expand
    }

    return expanded;
#endif
}

bool fileExists(const std::string& path) {
#ifdef _WIN32
    DWORD attrib = GetFileAttributesA(path.c_str());
    return (attrib != INVALID_FILE_ATTRIBUTES && !(attrib & FILE_ATTRIBUTE_DIRECTORY));
#else
    return access(path.c_str(), F_OK) == 0;
#endif
}

// ============================================================================
// System Functions
// ============================================================================

std::string getDefaultPlayerName() {
#ifdef _WIN32
    char buffer[UNLEN + 1];
    DWORD size = UNLEN + 1;
    if (GetUserNameA(buffer, &size)) {
        return std::string(buffer);
    }
    return "Player";
#else
    const char* login = getlogin();
    if (login != nullptr && login[0] != '\0') {
        return std::string(login);
    }

    struct passwd* pw = getpwuid(getuid());
    if (pw != nullptr && pw->pw_name != nullptr) {
        return std::string(pw->pw_name);
    }

    return "Player";
#endif
}

int64_t getCurrentTime() {
    return static_cast<int64_t>(time(nullptr));
}

// ============================================================================
// iOS-Specific Callbacks (no-op on desktop)
// ============================================================================

void setRenderCallback(RenderCallback callback) {
    s_renderCallback = callback;
}

void setInputRequestCallback(InputRequestCallback callback) {
    s_inputRequestCallback = callback;
}

void injectKeyInput(int key) {
    // On desktop with ncurses, we can use ungetch to inject input
    ungetch(key);
}

}  // namespace Platform

#endif  // !PLATFORM_IOS
