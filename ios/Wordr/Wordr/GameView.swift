import SwiftUI
import WordrCore

struct GameView: View {
    @Environment(GameModel.self) private var model
    @State private var showAbout = false
    @State private var showResult = false

    var body: some View {
        GeometryReader { geo in
            // Short phones (an iPhone SE) get tighter spacing and keys;
            // the tiles take whatever height is left
            let compact = geo.size.height < 720
            let keyHeight: CGFloat = compact ? 46 : 52
            let gap: CGFloat = compact ? 4 : 10
            let messageHeight: CGFloat = compact ? 44 : 52
            let fixed = 48 + gap + 44 + messageHeight + 12 + (keyHeight * 3 + 16) + 8
            VStack(spacing: 0) {
                header
                controls.padding(.top, gap)
                messageRow.frame(height: messageHeight)
                BoardView(maxHeight: geo.size.height - fixed)
                Spacer(minLength: 12)
                KeyboardView(keyHeight: keyHeight)
            }
            .padding(.bottom, 8)
        }
        .background(Theme.ground)
        .foregroundStyle(Theme.ink)
        .sheet(isPresented: $showAbout) { AboutView() }
        .sheet(isPresented: $showResult) { ResultView() }
        #if DEBUG
        // For screenshots: launch with "-show result" or "-show about"
        .onAppear {
            switch UserDefaults.standard.string(forKey: "show") {
            case "result": showResult = true
            case "about": showAbout = true
            default: break
            }
        }
        #endif
        .onChange(of: model.finishes) {
            Task {
                try? await Task.sleep(for: .seconds(1.2))
                showResult = true
            }
        }
    }

    /// The date, a refusal, or once the game is over, a button to the result
    @ViewBuilder
    private var messageRow: some View {
        if model.status != .playing && model.message == nil {
            Button {
                showResult = true
            } label: {
                Text(messageText + " · See result")
            }
            .buttonStyle(PillButton(compact: true))
        } else {
            Text(messageText)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Theme.muted)
                .animation(nil, value: messageText)
        }
    }

    private var messageText: String {
        if let m = model.message { return m }
        switch model.status {
        case .won: return "Got it in \(model.rows.count)!"
        case .lost: return "The word was \(model.answer.uppercased())"
        case .playing:
            if model.mode == .practice { return "Practice · \(model.length) letters" }
            let date = model.day.date.formatted(.dateTime.weekday(.wide).month(.wide).day())
            return "\(date) · \(model.length) letters"
        }
    }

    private var header: some View {
        HStack {
            IconButton(system: "info.circle", label: "How to play") { showAbout = true }
            Spacer()
            (Text("word") + Text("r").foregroundStyle(Theme.correct))
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .accessibilityLabel("wordr")
            Spacer()
            IconButton(system: "chart.bar", label: "Results") { showResult = true }
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
    }

    private var controls: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                modeButton("Daily", .daily)
                modeButton("Practice", .practice)
            }
            .padding(3)
            .background(Theme.absent, in: RoundedRectangle(cornerRadius: 12))

            HStack(spacing: 4) {
                ForEach(4...7, id: \.self) { n in
                    let on = n == model.length
                    Button("\(n)") { model.setLength(n) }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .frame(width: 44, height: 44)
                        .foregroundStyle(on ? .white : Theme.ink)
                        .background(Circle().fill(on ? Theme.ink : .clear))
                        .overlay(Circle().strokeBorder(on ? .clear : Theme.line, lineWidth: 2))
                        .accessibilityLabel("\(n) letters")
                        .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
    }

    private func modeButton(_ title: String, _ m: Mode) -> some View {
        let on = model.mode == m
        return Button(title) { model.setMode(m) }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .frame(height: 38)
            .foregroundStyle(on ? Theme.ink : Theme.muted)
            .background(
                RoundedRectangle(cornerRadius: 9)
                    .fill(on ? Color.white : .clear)
                    .shadow(color: on ? Theme.ink.opacity(0.15) : .clear, radius: 1, y: 1)
            )
            .accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct IconButton: View {
    let system: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 20, weight: .medium))
                .frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
    }
}

struct PillButton: ButtonStyle {
    var filled = true
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compact ? .subheadline.weight(.semibold) : .body.weight(.semibold))
            .padding(.horizontal, compact ? 18 : 22)
            .frame(minHeight: compact ? 40 : 50)
            .frame(maxWidth: filled ? nil : .infinity)
            .foregroundStyle(filled ? .white : Theme.ink)
            .background(Capsule().fill(filled ? Theme.ink : .clear))
            .overlay(Capsule().strokeBorder(filled ? .clear : Theme.line, lineWidth: 2))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

#Preview {
    GameView().environment(GameModel(store: UserDefaults(suiteName: "preview")!))
}
