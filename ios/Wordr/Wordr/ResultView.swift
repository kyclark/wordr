import SwiftUI
import WordrCore

/// The game's outcome and the daily results for this length
struct ResultView: View {
    @Environment(GameModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let stats = model.stats
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    IconButton(system: "xmark", label: "Close") { dismiss() }
                        .padding(.leading, -12)
                    Spacer()
                    Text("\(model.mode == .daily ? "Daily" : "Practice") · \(model.length) letters")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Theme.muted)
                    Spacer()
                    Color.clear.frame(width: 32, height: 44)
                }

                if model.mode == .daily {
                    Text(model.day.date.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                        .font(.subheadline)
                        .foregroundStyle(Theme.muted)
                        .padding(.top, 8)
                }
                Text(headline)
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                    .padding(.top, 2)

                if !model.rows.isEmpty {
                    pattern.padding(.top, 16)
                }

                HStack(spacing: 8) {
                    stat(stats.played, "Played")
                    stat(stats.solved, "Solved")
                    stat(stats.streak, "Streak")
                    stat(stats.best, "Best")
                }
                .padding(.top, 24)

                Text("GUESSES NEEDED")
                    .font(.caption.weight(.semibold))
                    .kerning(0.6)
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 24)
                    .padding(.bottom, 8)
                distribution(stats)

                if model.mode == .daily {
                    countdown
                        .frame(maxWidth: .infinity)
                        .padding(.top, 28)
                }

                VStack(spacing: 10) {
                    if model.mode == .daily {
                        Button("Practice a \(model.length)-letter word") {
                            model.setMode(.practice)
                            dismiss()
                        }
                        .buttonStyle(PillButton())
                    } else if model.status != .playing {
                        Button("New practice word") {
                            model.newPractice()
                            dismiss()
                        }
                        .buttonStyle(PillButton())
                    }
                    if model.status != .playing {
                        ShareLink(item: model.shareText) {
                            Text("Share the pattern")
                        }
                        .buttonStyle(PillButton(filled: false))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 14)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
        .background(Theme.ground)
        .foregroundStyle(Theme.ink)
        .presentationDragIndicator(.visible)
    }

    private var headline: String {
        switch model.status {
        case .won: "Solved in \(model.rows.count)"
        case .lost: model.answer.uppercased()
        case .playing: model.mode == .daily ? "Still playing" : "Practice"
        }
    }

    private var pattern: some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(model.rows.indices, id: \.self) { r in
                HStack(spacing: 5) {
                    ForEach(model.rows[r].marks.indices, id: \.self) { i in
                        let m = model.rows[r].marks[i]
                        RoundedRectangle(cornerRadius: m == .present ? 11 : 5, style: .continuous)
                            .fill(Theme.fill(m))
                            .frame(width: 22, height: 22)
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Your guesses, as marks")
    }

    private func stat(_ value: Int, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.system(size: 24, weight: .bold, design: .rounded))
            Text(label)
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func distribution(_ stats: Stats) -> some View {
        let most = max(stats.counts.max() ?? 0, 1)
        let today = model.mode == .daily && model.status == .won ? model.rows.count : 0
        return VStack(spacing: 4) {
            ForEach(0..<stats.counts.count, id: \.self) { i in
                let count = stats.counts[i]
                let on = i + 1 == today
                HStack(spacing: 8) {
                    Text("\(i + 1)").frame(width: 12)
                    GeometryReader { geo in
                        let w = max(30, geo.size.width * CGFloat(count) / CGFloat(most))
                        Text("\(count)")
                            .padding(.trailing, 8)
                            .frame(width: w, height: 20, alignment: .trailing)
                            .foregroundStyle(on ? .white : Theme.ink)
                            .background(on ? Theme.correct : Theme.absent,
                                        in: RoundedRectangle(cornerRadius: 5))
                    }
                    .frame(height: 20)
                }
                .font(.footnote.weight(.semibold))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(i + 1) guesses: \(count) games")
            }
        }
    }

    private var countdown: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let midnight = Calendar.current.startOfDay(
                for: Calendar.current.date(byAdding: .day, value: 1, to: context.date)!)
            let minutes = max(0, Int(midnight.timeIntervalSince(context.date) / 60))
            Text("Next daily word in \(minutes / 60) h \(minutes % 60) min")
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
        }
    }
}
