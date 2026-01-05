// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// UmoriaBridge.mm - Objective-C++ implementation bridging to C++ game engine

#import "UmoriaBridge.h"

// When building for iOS, include the platform headers
#ifdef PLATFORM_IOS
#include "platform/platform.h"
#include "platform/platform_types.h"
#endif

#import <dispatch/dispatch.h>

// Static callbacks
static void (^s_renderCallback)(NSArray<NSArray<NSDictionary *> *> *) = nil;
static void (^s_inputRequestCallback)(void) = nil;

@interface UmoriaGame ()
{
    dispatch_queue_t _gameQueue;
    BOOL _isRunning;
    NSInteger _dungeonLevel;
    NSInteger _playerHP;
    NSInteger _playerMaxHP;
}
@end

@implementation UmoriaGame

#pragma mark - Lifecycle

- (instancetype)init {
    self = [super init];
    if (self) {
        _gameQueue = dispatch_queue_create("com.umoria.gameloop", DISPATCH_QUEUE_SERIAL);
        _isRunning = NO;
        _dungeonLevel = 0;
        _playerHP = 0;
        _playerMaxHP = 0;
    }
    return self;
}

- (void)dealloc {
    [self quitGame];
}

- (void)startNewGameWithSeed:(uint32_t)seed {
    if (_isRunning) {
        return;
    }

    _isRunning = YES;

    dispatch_async(_gameQueue, ^{
#ifdef PLATFORM_IOS
        // Initialize platform
        if (!Platform::initialize()) {
            dispatch_async(dispatch_get_main_queue(), ^{
                self->_isRunning = NO;
                if ([self.delegate respondsToSelector:@selector(gameDidEnd)]) {
                    [self.delegate gameDidEnd];
                }
            });
            return;
        }

        // Set up callbacks
        Platform::setRenderCallback([self](const Platform::ScreenBuffer& buffer) {
            [self handleScreenUpdate:buffer];
        });

        Platform::setInputRequestCallback([self]() {
            [self handleInputRequest];
        });

        // Start the game
        // This would call: startMoria(seed, true, false);
#endif
    });
}

- (BOOL)loadGameFromPath:(NSString *)savePath {
    // Implementation would load game from save file
    return NO;
}

- (BOOL)saveGame {
    // Implementation would save current game
    return NO;
}

- (void)quitGame {
    _isRunning = NO;

#ifdef PLATFORM_IOS
    Platform::shutdown();
#endif

    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self.delegate respondsToSelector:@selector(gameDidEnd)]) {
            [self.delegate gameDidEnd];
        }
    });
}

#pragma mark - Input

- (void)sendKeyInput:(int)key {
#ifdef PLATFORM_IOS
    Platform::injectKeyInput(key);
#endif
}

- (void)sendCommands:(NSString *)commands {
    for (NSUInteger i = 0; i < commands.length; i++) {
        unichar c = [commands characterAtIndex:i];
        [self sendKeyInput:(int)c];
    }
}

- (void)sendDirection:(int)direction {
    // Map numpad direction to roguelike keys
    static const char directionKeys[] = {0, 'b', 'j', 'n', 'h', '.', 'l', 'y', 'k', 'u'};
    if (direction >= 1 && direction <= 9) {
        [self sendKeyInput:directionKeys[direction]];
    }
}

#pragma mark - State Queries

- (NSDictionary *)getPlayerStats {
    return @{
        @"hp": @(_playerHP),
        @"maxHp": @(_playerMaxHP),
        @"dungeonLevel": @(_dungeonLevel)
    };
}

- (NSArray<NSString *> *)getMessageHistory {
    // Would return actual message history from game
    return @[];
}

- (NSDictionary *)getMonsterInfoAtX:(int)x y:(int)y {
    // Would return monster info if present
    return nil;
}

- (NSDictionary *)getItemInfoAtX:(int)x y:(int)y {
    // Would return item info if present
    return nil;
}

#pragma mark - Internal

#ifdef PLATFORM_IOS
- (void)handleScreenUpdate:(const Platform::ScreenBuffer&)buffer {
    @autoreleasepool {
        NSMutableArray *rows = [NSMutableArray arrayWithCapacity:buffer.height];

        for (int y = 0; y < buffer.height; y++) {
            NSMutableArray *row = [NSMutableArray arrayWithCapacity:buffer.width];

            for (int x = 0; x < buffer.width; x++) {
                const Platform::ScreenCell& cell = buffer.at(x, y);
                NSDictionary *cellDict = @{
                    @"char": [NSString stringWithFormat:@"%c", cell.character],
                    @"fg": @(cell.foreground),
                    @"bg": @(cell.background),
                    @"bold": @(cell.bold)
                };
                [row addObject:cellDict];
            }

            [rows addObject:row];
        }

        dispatch_async(dispatch_get_main_queue(), ^{
            if ([self.delegate respondsToSelector:@selector(gameDidUpdateScreen:)]) {
                [self.delegate gameDidUpdateScreen:rows];
            }

            if (s_renderCallback) {
                s_renderCallback(rows);
            }
        });
    }
}
#endif

- (void)handleInputRequest {
    dispatch_async(dispatch_get_main_queue(), ^{
        if ([self.delegate respondsToSelector:@selector(gameDidRequestInput)]) {
            [self.delegate gameDidRequestInput];
        }

        if (s_inputRequestCallback) {
            s_inputRequestCallback();
        }
    });
}

#pragma mark - Platform Setup (Class Methods)

+ (BOOL)initializePlatform {
#ifdef PLATFORM_IOS
    return Platform::initialize() ? YES : NO;
#else
    return YES;
#endif
}

+ (void)shutdownPlatform {
#ifdef PLATFORM_IOS
    Platform::shutdown();
#endif
}

+ (void)setRenderCallback:(void (^)(NSArray<NSArray<NSDictionary *> *> *))callback {
    s_renderCallback = [callback copy];
}

+ (void)setInputRequestCallback:(void (^)(void))callback {
    s_inputRequestCallback = [callback copy];
}

+ (void)injectKeyInput:(int)key {
#ifdef PLATFORM_IOS
    Platform::injectKeyInput(key);
#endif
}

@end
