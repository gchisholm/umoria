// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// ControlPanelView - Touch controls for Umoria iOS

import SwiftUI

// MARK: - Control Panel View

struct ControlPanelView: View {
    @EnvironmentObject var gameEngine: GameEngine
    @State private var showKeyboard = false

    var body: some View {
        VStack(spacing: 12) {
            Divider()
                .background(Color.gray.opacity(0.3))

            HStack(spacing: 20) {
                // Directional pad
                DirectionalPadView()
                    .environmentObject(gameEngine)

                Spacer()

                // Quick action buttons
                QuickActionsView()
                    .environmentObject(gameEngine)

                Spacer()

                // Command buttons
                CommandButtonsView(showKeyboard: $showKeyboard)
                    .environmentObject(gameEngine)
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .background(Color.black.opacity(0.95))
        .sheet(isPresented: $showKeyboard) {
            VirtualKeyboardView()
                .environmentObject(gameEngine)
        }
    }
}

// MARK: - Directional Pad

struct DirectionalPadView: View {
    @EnvironmentObject var gameEngine: GameEngine

    private let buttonSize: CGFloat = 44

    var body: some View {
        VStack(spacing: 2) {
            // Top row: Y, K, U
            HStack(spacing: 2) {
                dpadButton("Y", direction: .upLeft)
                dpadButton("↑", direction: .up)
                dpadButton("U", direction: .upRight)
            }

            // Middle row: H, ., L
            HStack(spacing: 2) {
                dpadButton("←", direction: .left)
                dpadButton("•", direction: .stay)
                dpadButton("→", direction: .right)
            }

            // Bottom row: B, J, N
            HStack(spacing: 2) {
                dpadButton("B", direction: .downLeft)
                dpadButton("↓", direction: .down)
                dpadButton("N", direction: .downRight)
            }
        }
    }

    @ViewBuilder
    private func dpadButton(_ label: String, direction: GameEngine.Direction) -> some View {
        Button(action: {
            gameEngine.movePlayer(direction: direction)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }) {
            Text(label)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(.green)
                .frame(width: buttonSize, height: buttonSize)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Quick Actions

struct QuickActionsView: View {
    @EnvironmentObject var gameEngine: GameEngine

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                actionButton("i", label: "Inv")
                actionButton("e", label: "Equip")
                actionButton("E", label: "Eat")
            }
            HStack(spacing: 8) {
                actionButton("o", label: "Open")
                actionButton("c", label: "Close")
                actionButton("s", label: "Search")
            }
        }
    }

    @ViewBuilder
    private func actionButton(_ key: String, label: String) -> some View {
        Button(action: {
            if let char = key.first {
                gameEngine.sendKeyInput(char)
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }) {
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(.cyan)
                .frame(width: 50, height: 32)
                .background(Color.gray.opacity(0.2))
                .cornerRadius(4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Command Buttons

struct CommandButtonsView: View {
    @EnvironmentObject var gameEngine: GameEngine
    @Binding var showKeyboard: Bool

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                commandButton("?", label: "Help") {
                    gameEngine.sendKeyInput("?")
                }
                commandButton("M", label: "Map") {
                    gameEngine.sendKeyInput("M")
                }
            }
            HStack(spacing: 8) {
                commandButton("⌨", label: "Keys") {
                    showKeyboard = true
                }
                commandButton("⚙", label: "Menu") {
                    gameEngine.sendEscape()
                }
            }
        }
    }

    @ViewBuilder
    private func commandButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: {
            action()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }) {
            VStack(spacing: 2) {
                Text(icon)
                    .font(.system(size: 18))
                Text(label)
                    .font(.system(size: 9, design: .monospaced))
            }
            .foregroundColor(.yellow)
            .frame(width: 50, height: 44)
            .background(Color.gray.opacity(0.2))
            .cornerRadius(4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Virtual Keyboard

struct VirtualKeyboardView: View {
    @EnvironmentObject var gameEngine: GameEngine
    @Environment(\.dismiss) private var dismiss

    private let rows: [[String]] = [
        ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
        ["q", "w", "e", "r", "t", "y", "u", "i", "o", "p"],
        ["a", "s", "d", "f", "g", "h", "j", "k", "l", ";"],
        ["z", "x", "c", "v", "b", "n", "m", ",", ".", "/"]
    ]

    @State private var shiftEnabled = false
    @State private var ctrlEnabled = false

    var body: some View {
        VStack(spacing: 8) {
            // Header
            HStack {
                Text("Virtual Keyboard")
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .foregroundColor(.cyan)
            }
            .padding()

            // Modifier keys
            HStack(spacing: 12) {
                modifierButton("Shift", isActive: $shiftEnabled)
                modifierButton("Ctrl", isActive: $ctrlEnabled)
                Spacer()
                specialButton("ESC") { gameEngine.sendEscape() }
                specialButton("⏎") { gameEngine.sendEnter() }
                specialButton("⌫") { gameEngine.sendBackspace() }
            }
            .padding(.horizontal)

            // Character keys
            ForEach(rows, id: \.self) { row in
                HStack(spacing: 4) {
                    ForEach(row, id: \.self) { key in
                        keyButton(key)
                    }
                }
            }

            // Space bar
            Button(action: {
                gameEngine.sendKeyInput(" ")
            }) {
                Text("Space")
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.white)
                    .frame(width: 200, height: 40)
                    .background(Color.gray.opacity(0.3))
                    .cornerRadius(4)
            }
            .padding(.bottom)
        }
        .padding()
        .background(Color.black)
    }

    @ViewBuilder
    private func keyButton(_ key: String) -> some View {
        Button(action: {
            var keyToSend = shiftEnabled ? key.uppercased() : key
            if ctrlEnabled, let char = keyToSend.first {
                gameEngine.sendControlKey(char)
            } else if let char = keyToSend.first {
                gameEngine.sendKeyInput(char)
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }) {
            Text(shiftEnabled ? key.uppercased() : key)
                .font(.system(size: 16, weight: .medium, design: .monospaced))
                .foregroundColor(.white)
                .frame(width: 32, height: 40)
                .background(Color.gray.opacity(0.3))
                .cornerRadius(4)
        }
        .buttonStyle(PlainButtonStyle())
    }

    @ViewBuilder
    private func modifierButton(_ label: String, isActive: Binding<Bool>) -> some View {
        Button(action: {
            isActive.wrappedValue.toggle()
        }) {
            Text(label)
                .font(.system(size: 12, weight: .medium, design: .monospaced))
                .foregroundColor(isActive.wrappedValue ? .black : .white)
                .frame(width: 50, height: 36)
                .background(isActive.wrappedValue ? Color.yellow : Color.gray.opacity(0.3))
                .cornerRadius(4)
        }
        .buttonStyle(PlainButtonStyle())
    }

    @ViewBuilder
    private func specialButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: {
            action()
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        }) {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white)
                .frame(width: 44, height: 36)
                .background(Color.gray.opacity(0.3))
                .cornerRadius(4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Previews

struct ControlPanelView_Previews: PreviewProvider {
    static var previews: some View {
        VStack {
            Spacer()
            ControlPanelView()
                .environmentObject(GameEngine())
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
    }
}
