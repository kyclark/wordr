import SwiftUI
import WordrCore

/// Six rows of tiles: the guesses, the word being typed, then empty rows
struct BoardView: View {
    @Environment(GameModel.self) private var model
    /// The height the board may take
    let maxHeight: CGFloat

    var body: some View {
        let n = model.length
        let byWidth = (320 - CGFloat(n - 1) * 6) / CGFloat(n)
        let byHeight = (maxHeight - 5 * 6) / 6
        let size = max(28, min(58, byWidth, byHeight).rounded(.down))
        VStack(spacing: 6) {
            ForEach(0..<model.maxGuesses, id: \.self) { r in
                row(r, size: size)
            }
        }
    }

    @ViewBuilder
    private func row(_ r: Int, size: CGFloat) -> some View {
        let n = model.length
        if r < model.rows.count {
            let guess = model.rows[r]
            let letters = guess.word.map(String.init)
            HStack(spacing: 6) {
                ForEach(0..<n, id: \.self) { i in
                    TileView(letter: letters[i], mark: guess.marks[i], size: size,
                             delay: r == model.rows.count - 1 ? Double(i) * 0.09 : 0)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(rowLabel(letters, guess.marks))
        } else if r == model.rows.count && model.status == .playing {
            let letters = model.typed.map(String.init)
            HStack(spacing: 6) {
                ForEach(0..<n, id: \.self) { i in
                    TileView(letter: i < letters.count ? letters[i] : "", mark: nil,
                             size: size, delay: 0)
                }
            }
            .modifier(Shake(times: CGFloat(model.shakes)))
            .animation(.linear(duration: 0.35), value: model.shakes)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(model.typed.isEmpty ? "Your guess" : "Your guess: \(model.typed)")
        } else {
            HStack(spacing: 6) {
                ForEach(0..<n, id: \.self) { _ in
                    TileView(letter: "", mark: nil, size: size, delay: 0)
                }
            }
            .accessibilityHidden(true)
        }
    }

    private func rowLabel(_ letters: [String], _ marks: [Mark]) -> String {
        zip(letters, marks).map { letter, mark in
            switch mark {
            case .correct: "\(letter) right place"
            case .present: "\(letter) elsewhere"
            case .absent: "\(letter) not in word"
            }
        }.joined(separator: ", ")
    }
}

struct TileView: View {
    let letter: String
    let mark: Mark?
    let size: CGFloat
    let delay: Double
    @State private var shown = false

    var body: some View {
        let mark = shown ? self.mark : nil
        let shape = RoundedRectangle(cornerRadius: Theme.radius(mark, size: size),
                                     style: .continuous)
        Text(letter.uppercased())
            .font(Theme.letters(size * 0.5))
            .foregroundStyle(mark.map(Theme.text) ?? Theme.ink)
            .frame(width: size, height: size)
            .background(shape.fill(mark.map(Theme.fill) ?? .white))
            .overlay(shape.strokeBorder(border(mark), lineWidth: 2))
            .onAppear { reveal() }
            .onChange(of: self.mark) { reveal() }
    }

    private func border(_ mark: Mark?) -> Color {
        if let mark { return Theme.fill(mark) }
        return letter.isEmpty ? Theme.line : Theme.ink
    }

    /// Shows the mark, one tile after another in a new row
    private func reveal() {
        if self.mark == nil {
            shown = false
            return
        }
        if shown { return }
        if delay == 0 {
            shown = true
        } else {
            withAnimation(.spring(duration: 0.35, bounce: 0.3).delay(delay)) {
                shown = true
            }
        }
    }
}

/// Moves a view side to side, once per whole number of `times`
struct Shake: GeometryEffect {
    var times: CGFloat
    var animatableData: CGFloat {
        get { times }
        set { times = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 8 * sin(times * .pi * 4), y: 0))
    }
}
