# Umoria iOS Porting Plan

## Executive Summary

This document outlines a comprehensive plan to port **Umoria** (version 5.7.15), a classic 1983 roguelike dungeon crawler, to iOS while preserving its authentic retro ASCII aesthetic. The game is currently implemented in C++14 with ncurses for terminal rendering.

---

## 1. Codebase Analysis Summary

### 1.1 Current Architecture

| Component | Implementation | Lines of Code |
|-----------|---------------|---------------|
| Language | C++14 | ~31,755 |
| Build System | CMake 3.6+ | - |
| Display | ncurses library | - |
| Input | Terminal keyboard via ncurses | - |
| Audio | Terminal bell only (ASCII 0x07) | - |
| Save System | Binary file serialization | - |

### 1.2 Key Source File Categories

```
src/
├── Core Game Logic
│   ├── game_run.cpp      - Main game loop (playDungeon())
│   ├── game.cpp          - Game state management
│   ├── game_save.cpp     - Save/load system
│   └── game_death.cpp    - Death handling
│
├── Player Systems
│   ├── player.cpp        - Core player mechanics
│   ├── player_move.cpp   - Movement
│   ├── player_magic.cpp  - Spells
│   └── player_*.cpp      - Various player actions
│
├── Dungeon Systems
│   ├── dungeon.cpp           - Dungeon management
│   ├── dungeon_generate.cpp  - Procedural generation
│   └── dungeon_los.cpp       - Line of sight
│
├── UI Layer (MUST REPLACE)
│   ├── ui_io.cpp         - Terminal I/O (ncurses)
│   ├── ui.cpp            - Display rendering
│   └── ui_inventory.cpp  - Inventory screens
│
└── Data Files
    └── data_*.cpp        - Game content definitions
```

### 1.3 Platform Dependencies to Address

| Current Dependency | iOS Replacement |
|-------------------|-----------------|
| ncurses library | Custom UIKit/SpriteKit renderer |
| Terminal keyboard input | Touch gesture system |
| File system (~/paths) | iOS Documents directory |
| POSIX select() for input | iOS RunLoop/GCD |
| Terminal dimensions (80x24) | Adaptive layout |

---

## 2. iOS Porting Architecture

### 2.1 High-Level Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      iOS Application                         │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────┐ │
│  │   SwiftUI/UIKit │  │  Touch Input    │  │   Audio     │ │
│  │   View Layer    │  │  Controller     │  │   Engine    │ │
│  └────────┬────────┘  └────────┬────────┘  └──────┬──────┘ │
│           │                    │                   │        │
│  ┌────────┴────────────────────┴───────────────────┴──────┐ │
│  │              Platform Abstraction Layer                 │ │
│  │         (C++ interfaces for iOS integration)            │ │
│  └────────┬────────────────────┬───────────────────┬──────┘ │
│           │                    │                   │        │
│  ┌────────┴────────┐  ┌────────┴────────┐  ┌──────┴──────┐ │
│  │  Rendering      │  │  Input          │  │  File I/O   │ │
│  │  Interface      │  │  Interface      │  │  Interface  │ │
│  └────────┬────────┘  └────────┬────────┘  └──────┬──────┘ │
│           │                    │                   │        │
├───────────┴────────────────────┴───────────────────┴────────┤
│                  Umoria Core Game Engine                     │
│              (Existing C++ code, minimally modified)         │
└─────────────────────────────────────────────────────────────┘
```

### 2.2 New Project Structure

```
umoria-ios/
├── UmoriaCore/                    # C++ game engine (modified)
│   ├── src/                       # Original source files
│   ├── include/                   # Public headers
│   └── platform/                  # Platform abstraction
│       ├── platform.h             # Abstract interface
│       ├── platform_ios.mm        # iOS implementation
│       └── platform_types.h       # Cross-platform types
│
├── UmoriaApp/                     # iOS Application
│   ├── App/
│   │   ├── UmoriaApp.swift        # App entry point
│   │   └── AppDelegate.swift      # App lifecycle
│   │
│   ├── Rendering/
│   │   ├── RetroTerminalView.swift     # Main game view
│   │   ├── ASCIIRenderer.swift         # ASCII character rendering
│   │   ├── RetroFont.swift             # Monospace font handling
│   │   └── ColorPalette.swift          # CGA/terminal colors
│   │
│   ├── Input/
│   │   ├── TouchInputController.swift  # Touch handling
│   │   ├── VirtualKeyboard.swift       # On-screen keyboard
│   │   ├── GestureRecognizers.swift    # Custom gestures
│   │   └── DirectionalPad.swift        # D-pad control
│   │
│   ├── Audio/
│   │   ├── RetroAudioEngine.swift      # Sound effects
│   │   └── AudioAssets/                # 8-bit style sounds
│   │
│   ├── Bridge/
│   │   ├── UmoriaBridge.h              # Objective-C++ bridge
│   │   ├── UmoriaBridge.mm             # C++ to Swift bridge
│   │   └── GameState.swift             # Swift game state wrapper
│   │
│   └── Resources/
│       ├── Assets.xcassets             # App icons, images
│       ├── Fonts/                      # Retro monospace fonts
│       └── Data/                       # Game data files
│
├── UmoriaTests/                   # Unit tests
└── UmoriaUITests/                 # UI tests
```

---

## 3. Implementation Phases

### Phase 1: Platform Abstraction Layer (Foundation)

**Goal:** Create a clean abstraction that separates platform-specific code from game logic.

#### 3.1.1 Create Platform Interface Header

Create `src/platform/platform.h`:

```cpp
#pragma once

#include <string>
#include <functional>

namespace Platform {

// Display abstraction
struct ScreenChar {
    char character;
    uint8_t foreground;  // Color index 0-15
    uint8_t background;  // Color index 0-15
    bool bold;
};

struct ScreenBuffer {
    int width;
    int height;
    ScreenChar* buffer;
};

// Initialize the platform
bool initialize(int width, int height);
void shutdown();

// Rendering
void clearScreen();
void putChar(int x, int y, char ch, uint8_t fg, uint8_t bg);
void putString(int x, int y, const char* str, uint8_t fg, uint8_t bg);
void setCursorPosition(int x, int y);
void refresh();

// Input
char getKeyInput();                    // Blocking input
bool checkKeyAvailable();              // Non-blocking check
void flushInput();

// Audio
void playBeep();

// File I/O
std::string getDocumentsPath();
std::string getSaveFilePath();
std::string getDataFilePath(const std::string& filename);

// Callbacks for iOS integration
using RenderCallback = std::function<void(const ScreenBuffer&)>;
void setRenderCallback(RenderCallback callback);

using InputCallback = std::function<void(char)>;
void setInputCallback(InputCallback callback);

}  // namespace Platform
```

#### 3.1.2 Files to Modify

| File | Modifications Required |
|------|----------------------|
| `ui_io.cpp` | Replace ncurses calls with Platform:: calls |
| `game_files.cpp` | Use Platform::getDataFilePath() |
| `game_save.cpp` | Use Platform::getSaveFilePath() |
| `config.cpp` | Update file path handling |
| `main.cpp` | Add iOS initialization path |

#### 3.1.3 Refactoring Strategy for ui_io.cpp

Current ncurses-dependent functions to abstract:

```cpp
// Current (ncurses)              // New (Platform abstraction)
initscr()                    →    Platform::initialize()
endwin()                     →    Platform::shutdown()
clear()                      →    Platform::clearScreen()
mvaddch(y, x, ch)           →    Platform::putChar(x, y, ch, fg, bg)
mvaddstr(y, x, str)         →    Platform::putString(x, y, str, fg, bg)
move(y, x)                  →    Platform::setCursorPosition(x, y)
refresh()                   →    Platform::refresh()
getch()                     →    Platform::getKeyInput()
```

---

### Phase 2: iOS Rendering System (Retro Display)

**Goal:** Create an authentic retro terminal display using iOS frameworks.

#### 3.2.1 Retro Terminal Renderer

```swift
// RetroTerminalView.swift
import SwiftUI
import SpriteKit

class RetroTerminalView: SKView {
    // Terminal dimensions (classic 80x24)
    let columns = 80
    let rows = 24

    // Character cell size (calculated based on screen)
    var cellWidth: CGFloat = 0
    var cellHeight: CGFloat = 0

    // Screen buffer
    var screenBuffer: [[TerminalCell]] = []

    // Retro color palette (CGA-inspired)
    let colorPalette: [UIColor] = [
        UIColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 1.0),      // 0: Black
        UIColor(red: 0.0, green: 0.0, blue: 0.67, alpha: 1.0),     // 1: Blue
        UIColor(red: 0.0, green: 0.67, blue: 0.0, alpha: 1.0),     // 2: Green
        UIColor(red: 0.0, green: 0.67, blue: 0.67, alpha: 1.0),    // 3: Cyan
        UIColor(red: 0.67, green: 0.0, blue: 0.0, alpha: 1.0),     // 4: Red
        UIColor(red: 0.67, green: 0.0, blue: 0.67, alpha: 1.0),    // 5: Magenta
        UIColor(red: 0.67, green: 0.33, blue: 0.0, alpha: 1.0),    // 6: Brown
        UIColor(red: 0.67, green: 0.67, blue: 0.67, alpha: 1.0),   // 7: Light Gray
        UIColor(red: 0.33, green: 0.33, blue: 0.33, alpha: 1.0),   // 8: Dark Gray
        UIColor(red: 0.33, green: 0.33, blue: 1.0, alpha: 1.0),    // 9: Light Blue
        UIColor(red: 0.33, green: 1.0, blue: 0.33, alpha: 1.0),    // 10: Light Green
        UIColor(red: 0.33, green: 1.0, blue: 1.0, alpha: 1.0),     // 11: Light Cyan
        UIColor(red: 1.0, green: 0.33, blue: 0.33, alpha: 1.0),    // 12: Light Red
        UIColor(red: 1.0, green: 0.33, blue: 1.0, alpha: 1.0),     // 13: Light Magenta
        UIColor(red: 1.0, green: 1.0, blue: 0.33, alpha: 1.0),     // 14: Yellow
        UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),      // 15: White
    ]

    // Monospace font for authentic look
    var terminalFont: UIFont!
}

struct TerminalCell {
    var character: Character = " "
    var foregroundColor: Int = 7   // Light gray
    var backgroundColor: Int = 0   // Black
    var needsRedraw: Bool = true
}
```

#### 3.2.2 Retro Visual Effects

To maintain the authentic retro feel:

```swift
// RetroEffects.swift
class RetroEffects {
    // CRT scanline effect (optional, toggleable)
    func applyScanlines(to view: SKView) -> SKEffectNode

    // Phosphor glow effect
    func applyPhosphorGlow(to node: SKNode) -> SKEffectNode

    // Screen curvature (subtle barrel distortion)
    func applyCRTCurvature(to view: SKView)

    // Flicker effect for atmosphere
    func applySubtleFlicker(to node: SKNode)
}
```

#### 3.2.3 Recommended Retro Fonts

| Font Name | Style | Source |
|-----------|-------|--------|
| **DOS/V Font** | Classic DOS | Custom bitmap font |
| **Terminus** | Modern pixel | Open source |
| **IBM Plex Mono** | IBM-inspired | Google Fonts |
| **Perfect DOS VGA** | Authentic DOS | Free |

---

### Phase 3: Touch Input System

**Goal:** Design intuitive touch controls that map to the keyboard-based command system.

#### 3.3.1 Input Mapping Strategy

The game uses two input modes:
1. **Movement commands** (h/j/k/l/y/u/b/n or numpad)
2. **Action commands** (single letter commands)

```swift
// TouchInputController.swift
class TouchInputController {

    // Movement: 8-directional virtual D-pad
    enum Direction: Character {
        case upLeft = "y"      // 7
        case up = "k"          // 8
        case upRight = "u"     // 9
        case left = "h"        // 4
        case right = "l"       // 6
        case downLeft = "b"    // 1
        case down = "j"        // 2
        case downRight = "n"   // 3
        case stay = "."        // 5 (rest)
    }

    // Gesture mappings
    // - Tap on tile: Move toward that tile / interact
    // - Swipe: Quick movement in direction
    // - Long press: Open context menu
    // - Double tap: Repeat last command
    // - Pinch: Zoom map view
}
```

#### 3.3.2 Virtual Control Layout

```
┌─────────────────────────────────────────────────────────────┐
│                     GAME DISPLAY AREA                        │
│                        (80x24)                               │
│                                                              │
│  ┌──────────────────────────────────────────────────────┐   │
│  │                                                       │   │
│  │              ASCII Dungeon View                       │   │
│  │                                                       │   │
│  │                     @                                 │   │
│  │                                                       │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                              │
├─────────────────────────────────────────────────────────────┤
│                    CONTROL AREA                              │
│  ┌─────────┐                              ┌─────────────┐   │
│  │  Y ↑ U  │    [INV] [MAP] [MAGIC]       │ Quick Slots │   │
│  │  ← ● →  │    [EAT] [REST] [SEARCH]     │ [1][2][3]   │   │
│  │  B ↓ N  │    [?] [MENU] [MORE...]      │ [4][5][6]   │   │
│  └─────────┘                              └─────────────┘   │
│                                                              │
│  [KEYBOARD TOGGLE]           [COMMAND INPUT: _________]     │
└─────────────────────────────────────────────────────────────┘
```

#### 3.3.3 Gesture Recognition

```swift
// GestureRecognizers.swift
extension TouchInputController {

    func setupGestures(for view: UIView) {
        // Tap to move/interact
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))

        // Swipe for quick directional movement
        for direction in [UISwipeGestureRecognizer.Direction.up, .down, .left, .right] {
            let swipe = UISwipeGestureRecognizer(target: self, action: #selector(handleSwipe))
            swipe.direction = direction
            view.addGestureRecognizer(swipe)
        }

        // Long press for context menu
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress))

        // Double tap to repeat last command
        let doubleTap = UITapGestureRecognizer(target: self, action: #selector(handleDoubleTap))
        doubleTap.numberOfTapsRequired = 2
    }

    @objc func handleTap(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: gesture.view)
        let tileCoord = screenToTileCoordinate(location)

        // Calculate direction from player to tapped tile
        // Send appropriate movement command
    }
}
```

#### 3.3.4 Context Menu System

```swift
// ContextMenu.swift
struct GameContextMenu: View {
    let actions: [GameAction] = [
        GameAction(name: "Look", key: "x", icon: "eye"),
        GameAction(name: "Open", key: "o", icon: "door.left.hand.open"),
        GameAction(name: "Close", key: "c", icon: "door.left.hand.closed"),
        GameAction(name: "Search", key: "s", icon: "magnifyingglass"),
        GameAction(name: "Disarm", key: "D", icon: "exclamationmark.triangle"),
        GameAction(name: "Bash", key: "f", icon: "bolt.fill"),
    ]
}
```

---

### Phase 4: C++ to Swift Bridge

**Goal:** Create a clean Objective-C++ bridge between the C++ game engine and Swift UI.

#### 3.4.1 Bridge Header

```objc
// UmoriaBridge.h
#import <Foundation/Foundation.h>

@protocol UmoriaGameDelegate <NSObject>
- (void)gameDidUpdateScreen:(NSArray<NSArray<NSDictionary *> *> *)screenBuffer;
- (void)gameDidRequestInput;
- (void)gameDidEnd;
@end

@interface UmoriaGame : NSObject

@property (nonatomic, weak) id<UmoriaGameDelegate> delegate;

// Lifecycle
- (instancetype)init;
- (void)startNewGame;
- (void)loadGame:(NSString *)savePath;
- (void)saveGame;

// Input
- (void)sendKeyInput:(char)key;
- (void)sendCommand:(NSString *)command;

// State queries
- (BOOL)isGameRunning;
- (NSDictionary *)getPlayerStats;
- (NSArray *)getMessageHistory;

@end
```

#### 3.4.2 Bridge Implementation

```objc
// UmoriaBridge.mm
#import "UmoriaBridge.h"
#include "platform/platform.h"
#include "game.h"

@implementation UmoriaGame {
    dispatch_queue_t _gameQueue;
    BOOL _isRunning;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _gameQueue = dispatch_queue_create("com.umoria.gameloop", DISPATCH_QUEUE_SERIAL);
        _isRunning = NO;

        // Set up platform callbacks
        Platform::setRenderCallback([self](const Platform::ScreenBuffer& buffer) {
            [self handleScreenUpdate:buffer];
        });
    }
    return self;
}

- (void)startNewGame {
    dispatch_async(_gameQueue, ^{
        Platform::initialize(80, 24);
        _isRunning = YES;

        // Start the game loop
        startMoria(0, true, false);
    });
}

- (void)sendKeyInput:(char)key {
    Platform::injectKeyInput(key);
}

@end
```

#### 3.4.3 Swift Wrapper

```swift
// GameEngine.swift
import Foundation

@MainActor
class GameEngine: ObservableObject {
    private let bridge: UmoriaGame

    @Published var screenBuffer: [[TerminalCell]] = []
    @Published var isWaitingForInput: Bool = false
    @Published var playerStats: PlayerStats?

    init() {
        bridge = UmoriaGame()
        bridge.delegate = self
    }

    func startNewGame() {
        bridge.startNewGame()
    }

    func sendInput(_ character: Character) {
        bridge.sendKeyInput(Int8(character.asciiValue ?? 0))
    }
}

extension GameEngine: UmoriaGameDelegate {
    func gameDidUpdateScreen(_ screenBuffer: [[NSDictionary]]) {
        // Convert to Swift types and update published property
    }
}
```

---

### Phase 5: Audio System (Retro Sound)

**Goal:** Add optional 8-bit style sound effects while maintaining the retro aesthetic.

#### 3.5.1 Audio Design

```swift
// RetroAudioEngine.swift
import AVFoundation

class RetroAudioEngine {

    enum SoundEffect: String {
        case beep = "beep_8bit"
        case hit = "hit_8bit"
        case miss = "miss_8bit"
        case levelUp = "levelup_8bit"
        case death = "death_8bit"
        case doorOpen = "door_8bit"
        case pickup = "pickup_8bit"
        case drop = "drop_8bit"
        case spell = "spell_8bit"
        case stairs = "stairs_8bit"
    }

    // Settings
    var soundEnabled: Bool = true
    var volume: Float = 0.7

    func playSound(_ effect: SoundEffect) {
        guard soundEnabled else { return }
        // Play 8-bit style sound effect
    }

    // Optional: Ambient dungeon sounds
    func playAmbience(for dungeonLevel: Int) {
        // Subtle background audio
    }
}
```

#### 3.5.2 Sound Effect Triggers

Map game events to sound effects in the platform layer:

| Game Event | Sound Effect |
|------------|-------------|
| `terminalBellSound()` | beep |
| Player takes damage | hit |
| Attack misses | miss |
| Level up | levelUp |
| Player dies | death |
| Open door | doorOpen |
| Pick up item | pickup |
| Cast spell | spell |
| Use stairs | stairs |

---

### Phase 6: iOS-Specific Features

#### 3.6.1 Game Center Integration

```swift
// GameCenterManager.swift
import GameKit

class GameCenterManager {
    // Leaderboards
    func submitScore(_ score: Int, for leaderboardID: String)

    // Achievements
    enum Achievement: String {
        case firstKill = "achievement_first_kill"
        case reachLevel10 = "achievement_level_10"
        case defeatBalrog = "achievement_victory"
        case dieOfStarvation = "achievement_starved"
    }

    func unlockAchievement(_ achievement: Achievement)
}
```

#### 3.6.2 iCloud Save Sync

```swift
// CloudSaveManager.swift
import CloudKit

class CloudSaveManager {
    func syncSaveFile() async throws
    func listCloudSaves() async throws -> [SaveFile]
    func downloadSave(_ save: SaveFile) async throws
    func uploadSave(_ localPath: URL) async throws
}
```

#### 3.6.3 Haptic Feedback

```swift
// HapticManager.swift
import CoreHaptics

class HapticManager {
    func playImpact(for event: GameEvent) {
        switch event {
        case .playerHit:
            // Strong impact
        case .levelUp:
            // Success pattern
        case .death:
            // Heavy rumble
        case .doorOpen:
            // Light tap
        }
    }
}
```

#### 3.6.4 Accessibility

```swift
// AccessibilityManager.swift
class AccessibilityManager {
    // VoiceOver support
    func announceMessage(_ message: String)
    func describeCurrentTile()
    func describeNearbyMonsters()

    // Dynamic Type support
    func adjustFontSize(for category: UIContentSizeCategory)

    // High contrast mode
    var highContrastEnabled: Bool
}
```

---

## 4. File Modification Summary

### 4.1 Files Requiring Significant Changes

| File | Changes | Complexity |
|------|---------|------------|
| `ui_io.cpp` | Replace all ncurses with Platform API | High |
| `main.cpp` | Add iOS entry point, remove CLI args | Medium |
| `game_save.cpp` | Update file paths for iOS sandbox | Medium |
| `game_files.cpp` | Use Platform file path APIs | Medium |
| `config.cpp` | iOS-compatible configuration | Low |

### 4.2 Files Requiring Minor Changes

| File | Changes |
|------|---------|
| `game_run.cpp` | Add hooks for audio events |
| `player.cpp` | Add hooks for haptic feedback |
| `monster.cpp` | Add hooks for combat sounds |
| `scores.cpp` | Integrate with Game Center |

### 4.3 New Files to Create

| File | Purpose |
|------|---------|
| `platform/platform.h` | Platform abstraction interface |
| `platform/platform_ios.mm` | iOS implementation |
| `platform/platform_desktop.cpp` | Desktop fallback (keeps ncurses) |

---

## 5. Build Configuration

### 5.1 Xcode Project Setup

```
UmoriaApp.xcodeproj
├── Targets
│   ├── UmoriaApp (iOS)
│   │   ├── Build Settings
│   │   │   ├── C++ Language Dialect: C++14
│   │   │   ├── Enable Modules: Yes
│   │   │   └── Other C++ Flags: -DPLATFORM_IOS
│   │   └── Build Phases
│   │       ├── Compile Sources (C++ files)
│   │       └── Copy Bundle Resources (data files)
│   │
│   └── UmoriaCore (Static Library)
│       └── C++ game engine
│
└── Schemes
    ├── UmoriaApp-Debug
    └── UmoriaApp-Release
```

### 5.2 CMake iOS Support (Alternative)

```cmake
# CMakeLists.txt additions for iOS
if(IOS)
    set(CMAKE_OSX_DEPLOYMENT_TARGET "14.0")
    set(CMAKE_XCODE_ATTRIBUTE_IPHONEOS_DEPLOYMENT_TARGET "14.0")

    # Remove ncurses dependency
    set(PLATFORM_SOURCE "src/platform/platform_ios.mm")

    # Add iOS frameworks
    find_library(UIKIT_FRAMEWORK UIKit)
    find_library(AVFOUNDATION_FRAMEWORK AVFoundation)
endif()
```

---

## 6. Testing Strategy

### 6.1 Unit Tests

```swift
// GameEngineTests.swift
class GameEngineTests: XCTestCase {
    func testPlayerMovement()
    func testCombatCalculations()
    func testInventoryManagement()
    func testSaveLoadCycle()
    func testDungeonGeneration()
}
```

### 6.2 UI Tests

```swift
// UmoriaUITests.swift
class UmoriaUITests: XCTestCase {
    func testNewGameFlow()
    func testMovementGestures()
    func testVirtualKeyboard()
    func testInventoryScreen()
    func testSaveGame()
}
```

### 6.3 Device Testing Matrix

| Device | Screen Size | Priority |
|--------|-------------|----------|
| iPhone SE | Small | High |
| iPhone 15 | Standard | High |
| iPhone 15 Pro Max | Large | High |
| iPad Mini | Tablet Small | Medium |
| iPad Pro 12.9" | Tablet Large | Medium |

---

## 7. Implementation Timeline

### Milestone 1: Core Port (Foundation)
- Create platform abstraction layer
- Implement basic iOS rendering
- Basic touch input (movement only)
- Game compiles and runs on iOS

### Milestone 2: Complete Input System
- Full virtual keyboard
- Gesture controls
- Context menus
- Quick action buttons

### Milestone 3: Polish & Features
- Retro visual effects (scanlines, glow)
- Audio system
- iCloud save sync
- Game Center integration

### Milestone 4: Release Preparation
- Accessibility features
- Performance optimization
- App Store assets
- TestFlight beta testing

---

## 8. Retro Aesthetic Guidelines

### 8.1 Visual Principles

1. **Authentic ASCII**: Use only standard ASCII characters (32-126)
2. **Limited Palette**: Stick to 16-color CGA/EGA palette
3. **Monospace Only**: All text in fixed-width font
4. **No Modern UI**: Avoid rounded corners, gradients, shadows
5. **Pixel Perfect**: Crisp, unfiltered character rendering

### 8.2 Optional Enhancements (User Toggleable)

- CRT scanline overlay
- Phosphor glow effect
- Screen curvature
- VHS-style noise
- Amber/Green monochrome modes

### 8.3 What NOT to Do

- No sprite graphics replacing ASCII
- No smooth animations
- No modern UI elements in game view
- No high-resolution textures
- No anti-aliasing on game text

---

## 9. Risks and Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| ncurses removal breaks game logic | High | Thorough abstraction layer testing |
| Touch controls feel awkward | Medium | Extensive playtesting, multiple input options |
| Performance issues on older devices | Medium | Profile early, optimize rendering |
| Save file compatibility | Low | Version save format, migration code |
| App Store rejection | Low | Follow Apple guidelines, proper ratings |

---

## 10. Resources Required

### 10.1 Assets to Create

- [ ] App icon (all sizes)
- [ ] Launch screen
- [ ] Retro monospace font (or license existing)
- [ ] 8-bit sound effects
- [ ] App Store screenshots
- [ ] Preview video

### 10.2 Dependencies

| Dependency | Purpose | License |
|------------|---------|---------|
| None required | - | - |

The port intentionally minimizes external dependencies to reduce complexity and maintenance burden.

---

## 11. Conclusion

This iOS port of Umoria preserves the authentic 1983 roguelike experience while making it accessible to modern mobile players. The key principles are:

1. **Minimal core changes**: Abstract platform code, don't rewrite game logic
2. **Authentic aesthetics**: ASCII graphics, limited colors, no modern UI
3. **Thoughtful touch controls**: Map complex keyboard commands to intuitive gestures
4. **Optional enhancements**: Sound, haptics, and cloud saves enhance without changing the core

The modular architecture ensures the desktop version continues to work unchanged while enabling a native iOS experience.

---

*Document Version: 1.0*
*Created for: Umoria 5.7.15 → iOS Port*
*License: GPL-3.0-or-later (same as Umoria)*
