import SwiftUI
import WordrCore

/// The on-screen keyboard; each key shows the best mark its letter has had
struct KeyboardView: View {
    @Environment(GameModel.self) private var model
    var keyHeight: CGFloat = 52
    private let rows = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]

    var body: some View {
        GeometryReader { geo in
            let key = ((geo.size.width - 12 - 9 * 5) / 10).rounded(.down)
            VStack(spacing: 8) {
                ForEach(rows.indices, id: \.self) { i in
                    HStack(spacing: 5) {
                        if i == 2 {
                            wideKey(width: key * 1.5 + 2.5, label: "Enter") { model.submit() }
                        }
                        ForEach(rows[i].map(String.init), id: \.self) { letter in
                            letterKey(letter, width: key)
                        }
                        if i == 2 {
                            wideKey(width: key * 1.5 + 2.5, label: nil) { model.deleteLetter() }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: keyHeight * 3 + 16)
        .padding(.horizontal, 6)
    }

    private func letterKey(_ letter: String, width: CGFloat) -> some View {
        let mark = model.keys[letter]
        let fill: Color = switch mark {
        case .correct: Theme.correct
        case .present: Theme.present
        case .absent: Theme.ground
        case nil: Theme.key
        }
        let text: Color = switch mark {
        case .correct: .white
        case .absent: Theme.muted
        default: Theme.ink
        }
        return Button { model.type(letter) } label: {
            Text(letter.uppercased())
                .font(.system(size: 19, weight: .semibold, design: .rounded))
                .foregroundStyle(text)
                .frame(width: width, height: keyHeight)
                .background(fill, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    // Ruled out: an outline, not a filled key
                    if mark == .absent {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Theme.line, lineWidth: 1.5)
                    }
                }
        }
        .buttonStyle(KeyPress())
        .accessibilityLabel(keyLabel(letter, mark))
    }

    private func wideKey(width: CGFloat, label: String?,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group {
                if let label {
                    Text(label).font(.system(size: 14, weight: .semibold))
                } else {
                    Image(systemName: "delete.left").font(.system(size: 19, weight: .medium))
                }
            }
            .foregroundStyle(Theme.ink)
            .frame(width: width, height: keyHeight)
            .background(Theme.key, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(KeyPress())
        .accessibilityLabel(label ?? "Delete")
    }

    private func keyLabel(_ letter: String, _ mark: Mark?) -> String {
        switch mark {
        case .correct: "\(letter), right place"
        case .present: "\(letter), in the word"
        case .absent: "\(letter), not in the word"
        case nil: letter
        }
    }
}

struct KeyPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.6 : 1)
    }
}
