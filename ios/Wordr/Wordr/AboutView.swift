import SwiftUI
import WordrCore

/// How to play, and the word lists' notice
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                IconButton(system: "xmark", label: "Close") { dismiss() }
                    .padding(.leading, -12)

                Text("How to play")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .padding(.top, 8)
                Text("Find the hidden word in \(maxGuesses()) guesses. Pick \(minLength()) to \(maxLength()) letters. Each guess marks every letter:")
                    .padding(.top, 8)

                VStack(alignment: .leading, spacing: 12) {
                    legend("P", .correct, "Square, filled:", "in the word, in this spot")
                    legend("T", .present, "Round:", "in the word, somewhere else")
                    legend("S", .absent, "Faded:", "not in the word, or not that many times")
                }
                .padding(.top, 18)

                Text("The daily word changes at midnight and is the same on every phone. Practice games are unlimited.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 18)

                Text("WORD LISTS")
                    .font(.caption.weight(.semibold))
                    .kerning(0.6)
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 28)
                Text("From the English Speller Database (SCOWL) by Kevin Atkinson.")
                    .font(.subheadline)
                    .padding(.top, 6)
                Text(notice)
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .padding(.top, 10)

                Text("wordr \(version) · made at home")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 24)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
        .background(Theme.ground)
        .foregroundStyle(Theme.ink)
        .presentationDragIndicator(.visible)
    }

    /// The notice as written, with each paragraph's lines joined to fit
    /// the screen
    private var notice: String {
        wordListNotice()
            .components(separatedBy: "\n\n")
            .map { $0.split(whereSeparator: \.isNewline).joined(separator: " ") }
            .joined(separator: "\n\n")
            .replacingOccurrences(of: "  ", with: " ")
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }

    private func legend(_ letter: String, _ mark: Mark, _ name: String, _ meaning: String) -> some View {
        HStack(spacing: 14) {
            Text(letter)
                .font(Theme.letters(22))
                .foregroundStyle(Theme.text(mark))
                .frame(width: 44, height: 44)
                .background(Theme.fill(mark),
                            in: RoundedRectangle(cornerRadius: Theme.radius(mark, size: 44),
                                                 style: .continuous))
                .accessibilityHidden(true)
            (Text(name).bold() + Text(" " + meaning))
                .font(.subheadline)
        }
    }
}
