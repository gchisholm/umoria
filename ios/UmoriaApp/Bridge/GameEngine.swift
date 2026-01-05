// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// GameEngine - Swift wrapper for the Umoria C++ game engine

import Foundation
import Combine

// MARK: - Terminal Cell

/// Represents a single character cell in the terminal display
struct TerminalCell: Identifiable, Equatable {
    let id = UUID()
    var character: Character
    var foregroundColor: Int
    var backgroundColor: Int
    var bold: Bool

    init(character: Character = " ", fg: Int = 7, bg: Int = 0, bold: Bool = false) {
        self.character = character
        self.foregroundColor = fg
        self.backgroundColor = bg
        self.bold = bold
    }

    static func == (lhs: TerminalCell, rhs: TerminalCell) -> Bool {
        return lhs.character == rhs.character &&
               lhs.foregroundColor == rhs.foregroundColor &&
               lhs.backgroundColor == rhs.backgroundColor &&
               lhs.bold == rhs.bold
    }
}

// MARK: - Color Palette

/// CGA-compatible color palette
enum TerminalColor: Int, CaseIterable {
    case black = 0
    case blue = 1
    case green = 2
    case cyan = 3
    case red = 4
    case magenta = 5
    case brown = 6
    case lightGray = 7
    case darkGray = 8
    case lightBlue = 9
    case lightGreen = 10
    case lightCyan = 11
    case lightRed = 12
    case lightMagenta = 13
    case yellow = 14
    case white = 15

    var uiColor: UIColor {
        switch self {
        case .black:        return UIColor(red: 0.0, green: 0.0, blue: 0.0, alpha: 1.0)
        case .blue:         return UIColor(red: 0.0, green: 0.0, blue: 0.67, alpha: 1.0)
        case .green:        return UIColor(red: 0.0, green: 0.67, blue: 0.0, alpha: 1.0)
        case .cyan:         return UIColor(red: 0.0, green: 0.67, blue: 0.67, alpha: 1.0)
        case .red:          return UIColor(red: 0.67, green: 0.0, blue: 0.0, alpha: 1.0)
        case .magenta:      return UIColor(red: 0.67, green: 0.0, blue: 0.67, alpha: 1.0)
        case .brown:        return UIColor(red: 0.67, green: 0.33, blue: 0.0, alpha: 1.0)
        case .lightGray:    return UIColor(red: 0.67, green: 0.67, blue: 0.67, alpha: 1.0)
        case .darkGray:     return UIColor(red: 0.33, green: 0.33, blue: 0.33, alpha: 1.0)
        case .lightBlue:    return UIColor(red: 0.33, green: 0.33, blue: 1.0, alpha: 1.0)
        case .lightGreen:   return UIColor(red: 0.33, green: 1.0, blue: 0.33, alpha: 1.0)
        case .lightCyan:    return UIColor(red: 0.33, green: 1.0, blue: 1.0, alpha: 1.0)
        case .lightRed:     return UIColor(red: 1.0, green: 0.33, blue: 0.33, alpha: 1.0)
        case .lightMagenta: return UIColor(red: 1.0, green: 0.33, blue: 1.0, alpha: 1.0)
        case .yellow:       return UIColor(red: 1.0, green: 1.0, blue: 0.33, alpha: 1.0)
        case .white:        return UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0)
        }
    }

    var color: Color {
        Color(uiColor)
    }
}

// MARK: - Game State

enum GameState {
    case notStarted
    case running
    case waitingForInput
    case paused
    case gameOver
}

// MARK: - Game Engine

/// Main game engine class that manages the Umoria game
@MainActor
class GameEngine: ObservableObject {
    // Screen dimensions
    static let screenWidth = 80
    static let screenHeight = 24

    // Published properties for SwiftUI
    @Published var screenBuffer: [[TerminalCell]]
    @Published var gameState: GameState = .notStarted
    @Published var isWaitingForInput: Bool = false
    @Published var cursorPosition: (x: Int, y: Int) = (0, 0)

    // Game thread
    private var gameThread: Thread?
    private var isRunning = false

    // Input handling
    private let inputQueue = DispatchQueue(label: "com.umoria.input")

    init() {
        // Initialize screen buffer with empty cells
        screenBuffer = Array(repeating: Array(repeating: TerminalCell(), count: Self.screenWidth), count: Self.screenHeight)
    }

    // MARK: - Lifecycle

    func initialize() {
        guard gameState == .notStarted else { return }

        // Initialize the platform
        // In actual implementation, this would call UmoriaPlatformBridge.initializePlatform()
        print("GameEngine: Initializing...")

        // Set up callbacks
        setupCallbacks()
    }

    func startNewGame() {
        guard gameState != .running else { return }

        gameState = .running
        isRunning = true

        // Start game on background thread
        gameThread = Thread { [weak self] in
            self?.runGameLoop()
        }
        gameThread?.name = "UmoriaGameThread"
        gameThread?.start()
    }

    func loadGame(from path: String) {
        // Load saved game
        // Implementation would call into C++ bridge
    }

    func saveGame() {
        // Save current game
        // Implementation would call into C++ bridge
    }

    func quit() {
        isRunning = false
        gameState = .gameOver
    }

    // MARK: - Input

    func sendKeyInput(_ key: Character) {
        guard let asciiValue = key.asciiValue else { return }
        sendKeyInput(Int(asciiValue))
    }

    func sendKeyInput(_ keyCode: Int) {
        // Send key to game engine
        // In actual implementation: UmoriaPlatformBridge.sendKeyInput(Int32(keyCode))
        print("GameEngine: Key input \(keyCode)")

        // For demo purposes, echo the key to screen
        if keyCode >= 32 && keyCode < 127 {
            updateCell(x: cursorPosition.x, y: cursorPosition.y, character: Character(UnicodeScalar(keyCode)!))
            cursorPosition.x += 1
            if cursorPosition.x >= Self.screenWidth {
                cursorPosition.x = 0
                cursorPosition.y += 1
            }
        }
    }

    func sendControlKey(_ key: Character) {
        // Send control key (Ctrl+key)
        guard let asciiValue = key.uppercased().first?.asciiValue else { return }
        let controlCode = Int(asciiValue) & 0x1F
        sendKeyInput(controlCode)
    }

    func sendEscape() {
        sendKeyInput(27)
    }

    func sendEnter() {
        sendKeyInput(13)
    }

    func sendBackspace() {
        sendKeyInput(127)
    }

    // MARK: - Movement

    func movePlayer(direction: Direction) {
        let key: Character
        switch direction {
        case .up:        key = "k"
        case .down:      key = "j"
        case .left:      key = "h"
        case .right:     key = "l"
        case .upLeft:    key = "y"
        case .upRight:   key = "u"
        case .downLeft:  key = "b"
        case .downRight: key = "n"
        case .stay:      key = "."
        }
        sendKeyInput(key)
    }

    enum Direction {
        case up, down, left, right
        case upLeft, upRight, downLeft, downRight
        case stay
    }

    // MARK: - Screen Updates

    func updateCell(x: Int, y: Int, character: Character, fg: Int = 7, bg: Int = 0, bold: Bool = false) {
        guard x >= 0 && x < Self.screenWidth && y >= 0 && y < Self.screenHeight else { return }
        screenBuffer[y][x] = TerminalCell(character: character, fg: fg, bg: bg, bold: bold)
    }

    func clearScreen() {
        for y in 0..<Self.screenHeight {
            for x in 0..<Self.screenWidth {
                screenBuffer[y][x] = TerminalCell()
            }
        }
    }

    // MARK: - Private

    private func setupCallbacks() {
        // In actual implementation, set up C++ bridge callbacks
        // UmoriaPlatformBridge.setRenderCallback { [weak self] buffer in ... }
        // UmoriaPlatformBridge.setInputRequestCallback { [weak self] in ... }
    }

    private func runGameLoop() {
        // This would be replaced by actual game loop from C++
        // For now, just show a demo screen

        DispatchQueue.main.async { [weak self] in
            self?.showDemoScreen()
        }
    }

    private func showDemoScreen() {
        // Show a demo welcome screen
        let title = "UMORIA"
        let subtitle = "iOS Port"
        let instructions = "Tap to start"

        // Center the title
        let titleX = (Self.screenWidth - title.count) / 2
        let subtitleX = (Self.screenWidth - subtitle.count) / 2
        let instructionsX = (Self.screenWidth - instructions.count) / 2

        // Clear screen
        clearScreen()

        // Draw title
        for (i, char) in title.enumerated() {
            updateCell(x: titleX + i, y: 10, character: char, fg: TerminalColor.yellow.rawValue, bold: true)
        }

        // Draw subtitle
        for (i, char) in subtitle.enumerated() {
            updateCell(x: subtitleX + i, y: 12, character: char, fg: TerminalColor.lightCyan.rawValue)
        }

        // Draw instructions
        for (i, char) in instructions.enumerated() {
            updateCell(x: instructionsX + i, y: 16, character: char, fg: TerminalColor.lightGray.rawValue)
        }

        // Draw border
        for x in 0..<Self.screenWidth {
            updateCell(x: x, y: 0, character: "═", fg: TerminalColor.brown.rawValue)
            updateCell(x: x, y: Self.screenHeight - 1, character: "═", fg: TerminalColor.brown.rawValue)
        }
        for y in 0..<Self.screenHeight {
            updateCell(x: 0, y: y, character: "║", fg: TerminalColor.brown.rawValue)
            updateCell(x: Self.screenWidth - 1, y: y, character: "║", fg: TerminalColor.brown.rawValue)
        }
        updateCell(x: 0, y: 0, character: "╔", fg: TerminalColor.brown.rawValue)
        updateCell(x: Self.screenWidth - 1, y: 0, character: "╗", fg: TerminalColor.brown.rawValue)
        updateCell(x: 0, y: Self.screenHeight - 1, character: "╚", fg: TerminalColor.brown.rawValue)
        updateCell(x: Self.screenWidth - 1, y: Self.screenHeight - 1, character: "╝", fg: TerminalColor.brown.rawValue)
    }
}

// MARK: - SwiftUI Color Extension

import SwiftUI

extension Color {
    init(_ uiColor: UIColor) {
        self.init(uiColor: uiColor)
    }
}
