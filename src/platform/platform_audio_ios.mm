// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// platform_audio_ios.mm - iOS audio implementation using AVFoundation

#ifdef PLATFORM_IOS

#import <AVFoundation/AVFoundation.h>
#import <Foundation/Foundation.h>

#include "platform.h"
#include <string>
#include <unordered_map>

namespace {

// Audio player pool for concurrent sound effects
static const int kMaxConcurrentSounds = 8;
static AVAudioPlayer* s_audioPlayers[kMaxConcurrentSounds] = {nil};
static int s_nextPlayerIndex = 0;

// Sound file cache
static NSMutableDictionary<NSString*, NSURL*>* s_soundURLs = nil;

// Audio session configured flag
static bool s_audioSessionConfigured = false;

// Configure audio session for game sounds
void configureAudioSession() {
    if (s_audioSessionConfigured) {
        return;
    }

    @autoreleasepool {
        NSError* error = nil;
        AVAudioSession* session = [AVAudioSession sharedInstance];

        // Set category for game audio (allows mixing with other apps)
        [session setCategory:AVAudioSessionCategoryAmbient
                        mode:AVAudioSessionModeDefault
                     options:AVAudioSessionCategoryOptionMixWithOthers
                       error:&error];

        if (error) {
            NSLog(@"Failed to set audio session category: %@", error);
            return;
        }

        // Activate the session
        [session setActive:YES error:&error];
        if (error) {
            NSLog(@"Failed to activate audio session: %@", error);
            return;
        }

        s_audioSessionConfigured = true;
    }
}

// Get URL for a sound file
NSURL* getSoundURL(const std::string& soundName) {
    @autoreleasepool {
        if (s_soundURLs == nil) {
            s_soundURLs = [[NSMutableDictionary alloc] init];
        }

        NSString* name = [NSString stringWithUTF8String:soundName.c_str()];
        NSURL* url = s_soundURLs[name];

        if (url == nil) {
            // Try to find the sound in the app bundle
            NSBundle* bundle = [NSBundle mainBundle];

            // Try common audio formats
            NSArray* extensions = @[@"wav", @"aiff", @"mp3", @"m4a", @"caf"];
            for (NSString* ext in extensions) {
                NSString* path = [bundle pathForResource:name ofType:ext];
                if (path) {
                    url = [NSURL fileURLWithPath:path];
                    s_soundURLs[name] = url;
                    break;
                }
            }

            // Also try with "sounds" subdirectory
            if (url == nil) {
                for (NSString* ext in extensions) {
                    NSString* path = [bundle pathForResource:name
                                                      ofType:ext
                                                 inDirectory:@"sounds"];
                    if (path) {
                        url = [NSURL fileURLWithPath:path];
                        s_soundURLs[name] = url;
                        break;
                    }
                }
            }
        }

        return url;
    }
}

// Get next available audio player
AVAudioPlayer* getNextPlayer() {
    int index = s_nextPlayerIndex;
    s_nextPlayerIndex = (s_nextPlayerIndex + 1) % kMaxConcurrentSounds;

    // Stop any playing sound in this slot
    if (s_audioPlayers[index] && s_audioPlayers[index].isPlaying) {
        [s_audioPlayers[index] stop];
    }

    return s_audioPlayers[index];
}

}  // anonymous namespace

namespace Platform {

bool initializeAudio() {
    @autoreleasepool {
        configureAudioSession();

        // Pre-allocate audio player slots
        for (int i = 0; i < kMaxConcurrentSounds; i++) {
            s_audioPlayers[i] = nil;
        }

        return s_audioSessionConfigured;
    }
}

void shutdownAudio() {
    @autoreleasepool {
        // Stop and release all audio players
        for (int i = 0; i < kMaxConcurrentSounds; i++) {
            if (s_audioPlayers[i]) {
                [s_audioPlayers[i] stop];
                s_audioPlayers[i] = nil;
            }
        }

        // Clear sound cache
        if (s_soundURLs) {
            [s_soundURLs removeAllObjects];
            s_soundURLs = nil;
        }

        // Deactivate audio session
        if (s_audioSessionConfigured) {
            NSError* error = nil;
            [[AVAudioSession sharedInstance] setActive:NO error:&error];
            s_audioSessionConfigured = false;
        }
    }
}

void playSound(const std::string& soundName) {
    if (!s_audioSessionConfigured) {
        return;
    }

    @autoreleasepool {
        NSURL* url = getSoundURL(soundName);
        if (url == nil) {
            // Sound not found - this is OK, many sounds are optional
            return;
        }

        NSError* error = nil;
        AVAudioPlayer* player = [[AVAudioPlayer alloc] initWithContentsOfURL:url
                                                                       error:&error];
        if (error || player == nil) {
            NSLog(@"Failed to load sound '%s': %@", soundName.c_str(), error);
            return;
        }

        // Store in the player pool
        int index = s_nextPlayerIndex;
        s_nextPlayerIndex = (s_nextPlayerIndex + 1) % kMaxConcurrentSounds;

        if (s_audioPlayers[index] && s_audioPlayers[index].isPlaying) {
            [s_audioPlayers[index] stop];
        }
        s_audioPlayers[index] = player;

        // Configure and play
        player.volume = 1.0f;
        [player prepareToPlay];
        [player play];
    }
}

void playSoundWithVolume(const std::string& soundName, float volume) {
    if (!s_audioSessionConfigured) {
        return;
    }

    @autoreleasepool {
        NSURL* url = getSoundURL(soundName);
        if (url == nil) {
            return;
        }

        NSError* error = nil;
        AVAudioPlayer* player = [[AVAudioPlayer alloc] initWithContentsOfURL:url
                                                                       error:&error];
        if (error || player == nil) {
            return;
        }

        int index = s_nextPlayerIndex;
        s_nextPlayerIndex = (s_nextPlayerIndex + 1) % kMaxConcurrentSounds;

        if (s_audioPlayers[index] && s_audioPlayers[index].isPlaying) {
            [s_audioPlayers[index] stop];
        }
        s_audioPlayers[index] = player;

        player.volume = volume;
        [player prepareToPlay];
        [player play];
    }
}

void stopAllSounds() {
    @autoreleasepool {
        for (int i = 0; i < kMaxConcurrentSounds; i++) {
            if (s_audioPlayers[i] && s_audioPlayers[i].isPlaying) {
                [s_audioPlayers[i] stop];
            }
        }
    }
}

// Beep sound for errors (using system sound or generated tone)
void playBeep() {
    @autoreleasepool {
        // Try to play a beep sound file
        NSURL* url = getSoundURL("beep");
        if (url) {
            playSound("beep");
            return;
        }

        // Fall back to haptic feedback if available
#if TARGET_OS_IOS
        UIImpactFeedbackGenerator* generator = [[UIImpactFeedbackGenerator alloc]
            initWithStyle:UIImpactFeedbackStyleLight];
        [generator prepare];
        [generator impactOccurred];
#endif
    }
}

}  // namespace Platform

#endif  // PLATFORM_IOS
