// Copyright (c) 1981-86 Robert A. Koeneke
// Copyright (c) 1987-94 James E. Wilson
//
// SPDX-License-Identifier: GPL-3.0-or-later

// RetroTerminalView - ASCII terminal display with authentic retro styling

import SwiftUI

// MARK: - Retro Terminal View

struct RetroTerminalView: View {
    @EnvironmentObject var gameEngine: GameEngine

    // Retro styling options
    @AppStorage("scanlines") private var showScanlines = true
    @AppStorage("phosphorGlow") private var showPhosphorGlow = false
    @AppStorage("crtCurvature") private var showCRTCurvature = false

    var body: some View {
        GeometryReader { geometry in
            let cellSize = calculateCellSize(for: geometry.size)

            ZStack {
                // Background
                Color.black

                // Terminal content
                terminalContent(cellSize: cellSize)
                    .frame(width: cellSize.width * CGFloat(GameEngine.screenWidth),
                           height: cellSize.height * CGFloat(GameEngine.screenHeight))

                // Optional CRT effects
                if showScanlines {
                    ScanlinesOverlay()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(CGFloat(GameEngine.screenWidth) / CGFloat(GameEngine.screenHeight), contentMode: .fit)
    }

    // MARK: - Terminal Content

    @ViewBuilder
    private func terminalContent(cellSize: CGSize) -> some View {
        Canvas { context, size in
            let font = UIFont(name: "Menlo", size: min(cellSize.width * 0.9, cellSize.height * 0.9)) ?? UIFont.monospacedSystemFont(ofSize: cellSize.height * 0.8, weight: .regular)

            for y in 0..<GameEngine.screenHeight {
                for x in 0..<GameEngine.screenWidth {
                    let cell = gameEngine.screenBuffer[y][x]

                    // Calculate position
                    let xPos = CGFloat(x) * cellSize.width
                    let yPos = CGFloat(y) * cellSize.height

                    // Draw background if not black
                    if cell.backgroundColor != 0 {
                        let bgColor = TerminalColor(rawValue: cell.backgroundColor)?.uiColor ?? .black
                        context.fill(
                            Path(CGRect(x: xPos, y: yPos, width: cellSize.width, height: cellSize.height)),
                            with: .color(Color(bgColor))
                        )
                    }

                    // Draw character
                    let fgColor = TerminalColor(rawValue: cell.foregroundColor)?.uiColor ?? .gray
                    let text = Text(String(cell.character))
                        .font(Font(font))
                        .foregroundColor(Color(fgColor))

                    context.draw(
                        text,
                        at: CGPoint(x: xPos + cellSize.width / 2, y: yPos + cellSize.height / 2),
                        anchor: .center
                    )
                }
            }

            // Draw cursor
            let cursorX = CGFloat(gameEngine.cursorPosition.x) * cellSize.width
            let cursorY = CGFloat(gameEngine.cursorPosition.y) * cellSize.height
            context.fill(
                Path(CGRect(x: cursorX, y: cursorY + cellSize.height * 0.8, width: cellSize.width, height: cellSize.height * 0.15)),
                with: .color(.green)
            )
        }
    }

    // MARK: - Size Calculations

    private func calculateCellSize(for containerSize: CGSize) -> CGSize {
        let maxWidth = containerSize.width / CGFloat(GameEngine.screenWidth)
        let maxHeight = containerSize.height / CGFloat(GameEngine.screenHeight)
        let cellSize = min(maxWidth, maxHeight)
        return CGSize(width: cellSize, height: cellSize)
    }
}

// MARK: - Scanlines Overlay

struct ScanlinesOverlay: View {
    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                let lineSpacing: CGFloat = 2
                var y: CGFloat = 0

                while y < size.height {
                    context.fill(
                        Path(CGRect(x: 0, y: y, width: size.width, height: 1)),
                        with: .color(.black.opacity(0.15))
                    )
                    y += lineSpacing
                }
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Phosphor Glow Effect

struct PhosphorGlowModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .shadow(color: .green.opacity(0.3), radius: 2, x: 0, y: 0)
            .shadow(color: .green.opacity(0.2), radius: 4, x: 0, y: 0)
    }
}

// MARK: - Preview

struct RetroTerminalView_Previews: PreviewProvider {
    static var previews: some View {
        RetroTerminalView()
            .environmentObject(GameEngine())
            .preferredColorScheme(.dark)
    }
}
