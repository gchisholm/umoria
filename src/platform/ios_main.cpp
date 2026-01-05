// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// iOS-specific entry point for the Umoria game engine
// This file is compiled only when building for iOS

#ifdef PLATFORM_IOS

#include "../headers.h"
#include "platform.h"

// Forward declarations for game functions
extern void startMoria(uint32_t seed, bool new_game, bool roguelike_keys);
extern bool initializeScoreFile();
extern bool checkFilePermissions();

namespace iOS {

// Game state
static bool s_gameInitialized = false;
static bool s_gameRunning = false;

// Initialize the iOS game
bool initializeGame() {
    if (s_gameInitialized) {
        return true;
    }

    // Initialize the platform layer
    if (!Platform::initialize()) {
        return false;
    }

    // File permissions check is simpler on iOS (sandboxed)
    // No setuid/setgid needed

    s_gameInitialized = true;
    return true;
}

// Start a new game
void startNewGame(uint32_t seed, bool roguelikeKeys) {
    if (!s_gameInitialized) {
        if (!initializeGame()) {
            return;
        }
    }

    s_gameRunning = true;
    startMoria(seed, true, roguelikeKeys);
    s_gameRunning = false;
}

// Load an existing game
bool loadSavedGame(const char* savePath) {
    if (!s_gameInitialized) {
        if (!initializeGame()) {
            return false;
        }
    }

    if (savePath != nullptr && savePath[0] != '\0') {
        config::files::save_game = savePath;
    }

    s_gameRunning = true;
    startMoria(0, false, false);
    s_gameRunning = false;

    return true;
}

// Check if game is running
bool isGameRunning() {
    return s_gameRunning;
}

// Shutdown the game
void shutdownGame() {
    if (s_gameInitialized) {
        Platform::shutdown();
        s_gameInitialized = false;
    }
    s_gameRunning = false;
}

// Get the full path for a data file (in app bundle)
std::string getDataFilePath(const std::string& filename) {
    return Platform::getDataFilePath(filename);
}

// Get the full path for a save file (in Documents)
std::string getSaveFilePath(const std::string& filename) {
    return Platform::getSaveFilePath(filename);
}

}  // namespace iOS

#endif  // PLATFORM_IOS
