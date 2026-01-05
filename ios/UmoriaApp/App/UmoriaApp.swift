// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// Umoria iOS App Entry Point

import SwiftUI

@main
struct UmoriaApp: App {
    @StateObject private var gameEngine = GameEngine()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(gameEngine)
        }
    }
}

// MARK: - Main Content View

struct ContentView: View {
    @EnvironmentObject var gameEngine: GameEngine

    var body: some View {
        ZStack {
            // Black background for retro feel
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // Terminal display
                RetroTerminalView()
                    .environmentObject(gameEngine)

                // Control panel
                ControlPanelView()
                    .environmentObject(gameEngine)
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            gameEngine.initialize()
        }
    }
}

// MARK: - Preview

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(GameEngine())
    }
}
