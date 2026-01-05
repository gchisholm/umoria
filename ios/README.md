# Umoria iOS Port

This directory contains the iOS port of Umoria, maintaining the authentic retro ASCII aesthetic while providing touch-friendly controls.

## Project Structure

```
ios/
└── UmoriaApp/
    ├── App/
    │   └── UmoriaApp.swift          # App entry point
    ├── Rendering/
    │   └── RetroTerminalView.swift  # ASCII terminal renderer
    ├── Input/
    │   └── ControlPanelView.swift   # Touch controls (D-pad, buttons)
    ├── Bridge/
    │   ├── GameEngine.swift         # Swift game engine wrapper
    │   ├── UmoriaBridge.h           # Obj-C++ bridge header
    │   └── UmoriaBridge.mm          # Obj-C++ bridge implementation
    └── Resources/
        └── Info.plist               # App configuration
```

## Building

### Prerequisites

- Xcode 15.0 or later
- iOS 14.0+ deployment target
- macOS 14.0+ (Sonoma) for development

### Setup Instructions

1. **Create Xcode Project**:
   ```bash
   # Open Xcode and create a new iOS App project
   # Product Name: UmoriaApp
   # Interface: SwiftUI
   # Language: Swift
   ```

2. **Add Source Files**:
   - Add all Swift files from `ios/UmoriaApp/` to the project
   - Add the Objective-C++ bridge files (`.h` and `.mm`)
   - Add the C++ game engine from `src/` as a static library target

3. **Configure Build Settings**:
   ```
   - C++ Language Dialect: C++14
   - Enable Modules: YES
   - Preprocessor Macros: PLATFORM_IOS=1
   - Header Search Paths: $(SRCROOT)/../src
   ```

4. **Link Frameworks**:
   - UIKit
   - SwiftUI
   - AVFoundation (for audio)
   - GameKit (for Game Center, optional)
   - CloudKit (for iCloud saves, optional)

5. **Add Game Data Files**:
   - Copy `data/` directory contents to app bundle resources

### Building from Command Line

#### Using CMake (Recommended)

```bash
# Generate Xcode project from CMake
cd ios
mkdir build-ios && cd build-ios
cmake -G Xcode -DCMAKE_SYSTEM_NAME=iOS ..

# Build for simulator
xcodebuild -scheme UmoriaApp -sdk iphonesimulator build

# Build for device
xcodebuild -scheme UmoriaApp -sdk iphoneos build
```

#### Using existing Xcode project

```bash
# Build for simulator
xcodebuild -project UmoriaApp.xcodeproj -scheme UmoriaApp -sdk iphonesimulator

# Build for device
xcodebuild -project UmoriaApp.xcodeproj -scheme UmoriaApp -sdk iphoneos
```

### Build Configuration Files

The `UmoriaApp/Config/` directory contains xcconfig files for build settings:

- `Base.xcconfig` - Common settings (C++14, iOS 14+, preprocessor defines)
- `Debug.xcconfig` - Debug build settings
- `Release.xcconfig` - Release/distribution settings

## Architecture

### Platform Abstraction Layer

The C++ game engine uses a platform abstraction layer (`src/platform/platform.h`) that provides:

- **Display**: Screen buffer management, character rendering
- **Input**: Keyboard input queue with thread synchronization
- **Audio**: Sound effect playback
- **File I/O**: iOS sandbox-aware file paths

### Swift/C++ Bridge

The bridge uses Objective-C++ to connect Swift UI with the C++ game engine:

1. **Swift → Obj-C++**: `GameEngine.swift` calls `UmoriaBridge` methods
2. **Obj-C++ → C++**: `UmoriaBridge.mm` calls `Platform::` functions
3. **C++ → Obj-C++**: Platform callbacks notify `UmoriaBridge`
4. **Obj-C++ → Swift**: Delegate methods update `GameEngine`

### Touch Controls

The control scheme maps touch inputs to the original keyboard commands:

| Control | Maps To | Description |
|---------|---------|-------------|
| D-Pad | y/k/u/h/./l/b/j/n | 8-directional movement |
| Tap on tile | Movement | Pathfind to location |
| Quick buttons | i/e/E/o/c/s | Common actions |
| Virtual keyboard | Any key | Full input support |

## Features

### Implemented

- [x] Platform abstraction layer
- [x] iOS platform implementation
- [x] SwiftUI terminal renderer
- [x] Touch control panel
- [x] Virtual keyboard
- [x] Objective-C++ bridge

### Planned

- [ ] Full game loop integration
- [ ] iCloud save synchronization
- [ ] Game Center achievements
- [ ] Haptic feedback
- [ ] CRT visual effects (optional)
- [ ] 8-bit sound effects
- [ ] VoiceOver accessibility

## Retro Aesthetic

The port maintains the authentic retro feel:

- **80x24 character terminal display**
- **16-color CGA palette**
- **Monospace pixel font**
- **Optional scanline overlay**
- **No modern UI elements in game view**

## License

Umoria iOS port is licensed under GPL-3.0-or-later, same as the original game.

## Credits

- **Original Game**: Robert A. Koeneke (1983)
- **C Port**: James E. Wilson (1988)
- **iOS Port**: Based on Umoria 5.7.15
