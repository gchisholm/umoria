// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// UmoriaBridge.h - Objective-C interface to the Umoria C++ game engine

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Protocol for receiving game callbacks
@protocol UmoriaGameDelegate <NSObject>

/// Called when the screen buffer has been updated and needs to be rendered
/// @param screenBuffer A 2D array of dictionaries, each containing char, fg, bg, bold
- (void)gameDidUpdateScreen:(NSArray<NSArray<NSDictionary *> *> *)screenBuffer;

/// Called when the game is waiting for player input
- (void)gameDidRequestInput;

/// Called when the game has ended (player died or quit)
- (void)gameDidEnd;

@optional

/// Called when a message should be displayed
- (void)gameDidShowMessage:(NSString *)message;

/// Called when a sound effect should be played
- (void)gameDidRequestSound:(NSString *)soundName;

@end

/// Main bridge class for the Umoria game engine
@interface UmoriaGame : NSObject

/// Delegate for receiving game callbacks
@property (nonatomic, weak, nullable) id<UmoriaGameDelegate> delegate;

/// Whether the game is currently running
@property (nonatomic, readonly) BOOL isRunning;

/// Current dungeon level
@property (nonatomic, readonly) NSInteger dungeonLevel;

/// Player's current HP
@property (nonatomic, readonly) NSInteger playerHP;

/// Player's maximum HP
@property (nonatomic, readonly) NSInteger playerMaxHP;

#pragma mark - Lifecycle

/// Initialize the game bridge
- (instancetype)init;

/// Start a new game
/// @param seed Optional random seed (0 for random)
- (void)startNewGameWithSeed:(uint32_t)seed;

/// Load a saved game
/// @param savePath Path to the save file
/// @return YES if load was successful
- (BOOL)loadGameFromPath:(NSString *)savePath;

/// Save the current game
/// @return YES if save was successful
- (BOOL)saveGame;

/// Quit the game
- (void)quitGame;

#pragma mark - Input

/// Send a single key input to the game
/// @param key ASCII code of the key
- (void)sendKeyInput:(int)key;

/// Send a string of commands to the game
/// @param commands String of commands
- (void)sendCommands:(NSString *)commands;

/// Send a direction command
/// @param direction Direction (1-9, like numpad)
- (void)sendDirection:(int)direction;

#pragma mark - State Queries

/// Get the current player stats as a dictionary
- (NSDictionary *)getPlayerStats;

/// Get the message history
- (NSArray<NSString *> *)getMessageHistory;

/// Get information about a monster at the given position
- (nullable NSDictionary *)getMonsterInfoAtX:(int)x y:(int)y;

/// Get information about an item at the given position
- (nullable NSDictionary *)getItemInfoAtX:(int)x y:(int)y;

#pragma mark - Platform Setup

/// Initialize the platform subsystem
+ (BOOL)initializePlatform;

/// Shutdown the platform subsystem
+ (void)shutdownPlatform;

/// Set the render callback
+ (void)setRenderCallback:(void (^)(NSArray<NSArray<NSDictionary *> *> *screenBuffer))callback;

/// Set the input request callback
+ (void)setInputRequestCallback:(void (^)(void))callback;

/// Inject a key input (thread-safe)
+ (void)injectKeyInput:(int)key;

@end

NS_ASSUME_NONNULL_END
