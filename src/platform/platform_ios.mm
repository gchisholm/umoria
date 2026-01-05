// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// Platform implementation for iOS
// This provides the bridge between the C++ game engine and iOS UI layer

#ifdef PLATFORM_IOS

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

#include "platform.h"
#include "platform_types.h"

#include <queue>
#include <mutex>
#include <condition_variable>
#include <ctime>

namespace Platform {

// ============================================================================
// Static State
// ============================================================================

static bool s_initialized = false;

// Screen buffer
static ScreenBuffer* s_screenBuffer = nullptr;
static ScreenBuffer* s_savedScreen = nullptr;

// Cursor position
static CursorPos s_cursorPos;

// Input queue with thread synchronization
static std::queue<int> s_inputQueue;
static std::mutex s_inputMutex;
static std::condition_variable s_inputCondition;

// Callbacks for iOS integration
static RenderCallback s_renderCallback = nullptr;
static InputRequestCallback s_inputRequestCallback = nullptr;

// ============================================================================
// Platform Type
// ============================================================================

PlatformType getPlatformType() {
    return PlatformType::iOS;
}

bool isIOSPlatform() {
    return true;
}

// ============================================================================
// Platform Lifecycle
// ============================================================================

bool initialize() {
    if (s_initialized) {
        return true;
    }

    // Allocate screen buffer
    s_screenBuffer = new ScreenBuffer(SCREEN_WIDTH, SCREEN_HEIGHT);
    s_savedScreen = new ScreenBuffer(SCREEN_WIDTH, SCREEN_HEIGHT);

    // Clear the screen buffer
    for (int y = 0; y < SCREEN_HEIGHT; y++) {
        for (int x = 0; x < SCREEN_WIDTH; x++) {
            s_screenBuffer->at(x, y) = ScreenCell(' ', DEFAULT_FG, DEFAULT_BG, false);
        }
    }

    s_initialized = true;
    return true;
}

void shutdown() {
    if (!s_initialized) {
        return;
    }

    delete s_screenBuffer;
    s_screenBuffer = nullptr;

    delete s_savedScreen;
    s_savedScreen = nullptr;

    s_initialized = false;
}

bool isInitialized() {
    return s_initialized;
}

// ============================================================================
// Display Functions
// ============================================================================

void clearScreen() {
    if (s_screenBuffer == nullptr) return;

    for (int y = 0; y < SCREEN_HEIGHT; y++) {
        for (int x = 0; x < SCREEN_WIDTH; x++) {
            s_screenBuffer->at(x, y) = ScreenCell(' ', DEFAULT_FG, DEFAULT_BG, false);
        }
    }
}

void clearToEndOfLine(int x, int y) {
    if (s_screenBuffer == nullptr) return;
    if (y < 0 || y >= SCREEN_HEIGHT) return;

    for (int i = x; i < SCREEN_WIDTH; i++) {
        if (i >= 0) {
            s_screenBuffer->at(i, y) = ScreenCell(' ', DEFAULT_FG, DEFAULT_BG, false);
        }
    }
}

void clearToBottom(int row) {
    if (s_screenBuffer == nullptr) return;

    for (int y = row; y < SCREEN_HEIGHT; y++) {
        for (int x = 0; x < SCREEN_WIDTH; x++) {
            s_screenBuffer->at(x, y) = ScreenCell(' ', DEFAULT_FG, DEFAULT_BG, false);
        }
    }
}

void putChar(int x, int y, char ch) {
    putCharWithColor(x, y, ch, DEFAULT_FG, DEFAULT_BG);
}

void putCharWithColor(int x, int y, char ch, uint8_t fg, uint8_t bg) {
    if (s_screenBuffer == nullptr) return;
    if (x < 0 || x >= SCREEN_WIDTH || y < 0 || y >= SCREEN_HEIGHT) return;

    s_screenBuffer->at(x, y) = ScreenCell(ch, fg, bg, false);
}

void putString(int x, int y, const char* str) {
    putStringWithColor(x, y, str, DEFAULT_FG, DEFAULT_BG);
}

void putStringWithColor(int x, int y, const char* str, uint8_t fg, uint8_t bg) {
    if (s_screenBuffer == nullptr || str == nullptr) return;
    if (y < 0 || y >= SCREEN_HEIGHT) return;

    int pos = x;
    while (*str != '\0' && pos < SCREEN_WIDTH) {
        if (pos >= 0) {
            s_screenBuffer->at(pos, y) = ScreenCell(*str, fg, bg, false);
        }
        str++;
        pos++;
    }
}

void moveCursor(int x, int y) {
    s_cursorPos.x = x;
    s_cursorPos.y = y;
}

CursorPos getCursorPosition() {
    return s_cursorPos;
}

void refresh() {
    if (s_renderCallback != nullptr && s_screenBuffer != nullptr) {
        s_renderCallback(*s_screenBuffer);
    }
}

void saveScreen() {
    if (s_screenBuffer == nullptr || s_savedScreen == nullptr) return;

    for (int y = 0; y < SCREEN_HEIGHT; y++) {
        for (int x = 0; x < SCREEN_WIDTH; x++) {
            s_savedScreen->at(x, y) = s_screenBuffer->at(x, y);
        }
    }
}

void restoreScreen() {
    if (s_screenBuffer == nullptr || s_savedScreen == nullptr) return;

    for (int y = 0; y < SCREEN_HEIGHT; y++) {
        for (int x = 0; x < SCREEN_WIDTH; x++) {
            s_screenBuffer->at(x, y) = s_savedScreen->at(x, y);
        }
    }
}

int getScreenWidth() {
    return SCREEN_WIDTH;
}

int getScreenHeight() {
    return SCREEN_HEIGHT;
}

// ============================================================================
// Input Functions
// ============================================================================

int getKeyInput() {
    // Notify iOS layer that we're waiting for input
    if (s_inputRequestCallback != nullptr) {
        // Dispatch to main thread
        dispatch_async(dispatch_get_main_queue(), ^{
            s_inputRequestCallback();
        });
    }

    // Wait for input
    std::unique_lock<std::mutex> lock(s_inputMutex);
    s_inputCondition.wait(lock, []{ return !s_inputQueue.empty(); });

    int key = s_inputQueue.front();
    s_inputQueue.pop();
    return key;
}

bool checkKeyAvailable(int microseconds) {
    std::unique_lock<std::mutex> lock(s_inputMutex);

    if (!s_inputQueue.empty()) {
        return true;
    }

    if (microseconds <= 0) {
        return false;
    }

    // Wait with timeout
    auto timeout = std::chrono::microseconds(microseconds);
    return s_inputCondition.wait_for(lock, timeout, []{ return !s_inputQueue.empty(); });
}

void flushInput() {
    std::lock_guard<std::mutex> lock(s_inputMutex);
    while (!s_inputQueue.empty()) {
        s_inputQueue.pop();
    }
}

// ============================================================================
// Audio Functions
// ============================================================================

void playBeep() {
    // Play system sound on iOS
    dispatch_async(dispatch_get_main_queue(), ^{
        AudioServicesPlaySystemSound(1057);  // System beep
    });
}

// ============================================================================
// File System Functions
// ============================================================================

std::string getDocumentsPath() {
    @autoreleasepool {
        NSArray* paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
        if (paths.count > 0) {
            NSString* documentsPath = paths[0];
            return std::string([documentsPath UTF8String]);
        }
        return "";
    }
}

std::string getSaveFilePath(const std::string& filename) {
    std::string docsPath = getDocumentsPath();
    if (docsPath.empty()) {
        return filename;
    }

    std::string saveName = filename.empty() ? "game.sav" : filename;
    return docsPath + "/" + saveName;
}

std::string getDataFilePath(const std::string& filename) {
    @autoreleasepool {
        NSBundle* bundle = [NSBundle mainBundle];
        NSString* resourcePath = [bundle resourcePath];

        // First check in bundle's data directory
        NSString* dataPath = [resourcePath stringByAppendingPathComponent:@"data"];
        NSString* filePath = [dataPath stringByAppendingPathComponent:
                              [NSString stringWithUTF8String:filename.c_str()]];

        if ([[NSFileManager defaultManager] fileExistsAtPath:filePath]) {
            return std::string([filePath UTF8String]);
        }

        // Fall back to direct bundle resource
        filePath = [resourcePath stringByAppendingPathComponent:
                    [NSString stringWithUTF8String:filename.c_str()]];
        return std::string([filePath UTF8String]);
    }
}

std::string getScoresFilePath() {
    return getSaveFilePath("scores.dat");
}

std::string expandPath(const std::string& path) {
    // No tilde expansion needed on iOS
    return path;
}

bool fileExists(const std::string& path) {
    @autoreleasepool {
        NSString* nsPath = [NSString stringWithUTF8String:path.c_str()];
        return [[NSFileManager defaultManager] fileExistsAtPath:nsPath];
    }
}

// ============================================================================
// System Functions
// ============================================================================

std::string getDefaultPlayerName() {
    @autoreleasepool {
        // Try to get device name or a reasonable default
        NSString* deviceName = [[UIDevice currentDevice] name];
        if (deviceName != nil && deviceName.length > 0) {
            // Device names are often like "John's iPhone" - extract first name
            NSRange apostrophe = [deviceName rangeOfString:@"'"];
            if (apostrophe.location != NSNotFound && apostrophe.location > 0) {
                NSString* name = [deviceName substringToIndex:apostrophe.location];
                // Limit to reasonable length
                if (name.length > 20) {
                    name = [name substringToIndex:20];
                }
                return std::string([name UTF8String]);
            }
        }
        return "Adventurer";
    }
}

int64_t getCurrentTime() {
    return static_cast<int64_t>(time(nullptr));
}

// ============================================================================
// iOS-Specific Callbacks
// ============================================================================

void setRenderCallback(RenderCallback callback) {
    s_renderCallback = callback;
}

void setInputRequestCallback(InputRequestCallback callback) {
    s_inputRequestCallback = callback;
}

void injectKeyInput(int key) {
    {
        std::lock_guard<std::mutex> lock(s_inputMutex);
        s_inputQueue.push(key);
    }
    s_inputCondition.notify_one();
}

}  // namespace Platform

// ============================================================================
// Objective-C Bridge Interface
// ============================================================================

@interface UmoriaPlatformBridge : NSObject

+ (BOOL)initializePlatform;
+ (void)shutdownPlatform;
+ (void)sendKeyInput:(int)key;
+ (void)setRenderCallback:(void (^)(NSArray<NSArray<NSDictionary*>*>*))callback;
+ (void)setInputRequestCallback:(void (^)(void))callback;

@end

@implementation UmoriaPlatformBridge

+ (BOOL)initializePlatform {
    return Platform::initialize() ? YES : NO;
}

+ (void)shutdownPlatform {
    Platform::shutdown();
}

+ (void)sendKeyInput:(int)key {
    Platform::injectKeyInput(key);
}

+ (void)setRenderCallback:(void (^)(NSArray<NSArray<NSDictionary*>*>*))callback {
    if (callback == nil) {
        Platform::setRenderCallback(nullptr);
        return;
    }

    Platform::setRenderCallback([callback](const Platform::ScreenBuffer& buffer) {
        @autoreleasepool {
            NSMutableArray* rows = [NSMutableArray arrayWithCapacity:buffer.height];

            for (int y = 0; y < buffer.height; y++) {
                NSMutableArray* row = [NSMutableArray arrayWithCapacity:buffer.width];

                for (int x = 0; x < buffer.width; x++) {
                    const Platform::ScreenCell& cell = buffer.at(x, y);
                    NSDictionary* cellDict = @{
                        @"char": [NSString stringWithFormat:@"%c", cell.character],
                        @"fg": @(cell.foreground),
                        @"bg": @(cell.background),
                        @"bold": @(cell.bold)
                    };
                    [row addObject:cellDict];
                }

                [rows addObject:row];
            }

            // Dispatch callback on main thread
            dispatch_async(dispatch_get_main_queue(), ^{
                callback(rows);
            });
        }
    });
}

+ (void)setInputRequestCallback:(void (^)(void))callback {
    if (callback == nil) {
        Platform::setInputRequestCallback(nullptr);
        return;
    }

    Platform::setInputRequestCallback([callback]() {
        callback();
    });
}

@end

#endif  // PLATFORM_IOS
