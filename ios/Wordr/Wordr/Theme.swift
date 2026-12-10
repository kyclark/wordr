import SwiftUI
import WordrCore

/// The "Ink & Marigold" look: colours, and the shape of each mark
enum Theme {
    static let ground = Color(hex: 0xF5F6F8)
    static let ink = Color(hex: 0x1C2030)
    static let muted = Color(hex: 0x5B6273)
    static let line = Color(hex: 0xD3D6DD)
    static let card = Color.white
    static let correct = Color(hex: 0x3A43A8)
    static let present = Color(hex: 0xF0B429)
    static let absent = Color(hex: 0xE6E8EC)
    static let key = Color(hex: 0xE2E5EB)

    /// Tiles and keys use a rounded face
    static func letters(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func fill(_ mark: Mark) -> Color {
        switch mark {
        case .correct: correct
        case .present: present
        case .absent: absent
        }
    }

    static func text(_ mark: Mark) -> Color {
        switch mark {
        case .correct: .white
        case .present: ink
        case .absent: muted
        }
    }

    /// Right place: a square; elsewhere in the word: a circle. The shapes
    /// tell the marks apart without colour.
    static func radius(_ mark: Mark?, size: CGFloat) -> CGFloat {
        mark == .present ? size / 2 : min(8, size / 6)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
