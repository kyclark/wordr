import Foundation
import Observation
import WordrCore

enum Mode: String {
    case daily, practice
}

/// A calendar day on this phone
struct Day: Equatable {
    let year: Int
    let month: Int
    let day: Int

    static func today(_ now: Date = .now) -> Day {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: now)
        return Day(year: c.year!, month: c.month!, day: c.day!)
    }

    /// "2026-12-10", for saved games and results
    var key: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    var date: Date {
        Calendar.current.date(
            from: DateComponents(year: year, month: month, day: day))!
    }

    func adding(days: Int) -> Day {
        Day.today(Calendar.current.date(byAdding: .day, value: days, to: date)!)
    }
}

/// Daily results for one length
struct Stats {
    var played = 0
    var solved = 0
    var streak = 0
    var best = 0
    /// Games solved in 1...6 guesses
    var counts = Array(repeating: 0, count: 6)
}

/// The game on screen. The rules are in Rust (WordrCore); this keeps the
/// typing, saves games so they survive the app closing, and keeps daily
/// results.
///
/// Saved, in UserDefaults:
///   daily.<len>.<yyyy-mm-dd>   words guessed in that day's game
///   practice.<len>.seed        the practice game's seed
///   practice.<len>.guesses     its words guessed
///   results.<len>              [yyyy-mm-dd: guesses], 0 for a loss
@Observable
final class GameModel {
    private(set) var mode: Mode
    private(set) var length: Int
    private(set) var day = Day.today()
    private(set) var rows: [GuessRow] = []
    private(set) var keys: [String: Mark] = [:]
    private(set) var status: Status = .playing
    var typed = ""
    var message: String?
    /// Goes up by one on each refused guess, to shake the row
    private(set) var shakes = 0
    /// Goes up by one when a daily game ends, to show the result
    private(set) var finishes = 0

    private var game: WordrGame
    private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
        let saved = store.integer(forKey: "length")
        length = (4...7).contains(saved) ? saved : 5
        mode = Mode(rawValue: store.string(forKey: "mode") ?? "") ?? .daily
        game = try! WordrGame.random(length: 5, seed: 0)
        load()
    }

    var maxGuesses: Int { Int(WordrCore.maxGuesses()) }
    var answer: String { game.answer() }

    // MARK: Choosing a game

    func setMode(_ m: Mode) {
        guard m != mode else { return }
        mode = m
        store.set(m.rawValue, forKey: "mode")
        load()
    }

    func setLength(_ n: Int) {
        guard n != length else { return }
        length = n
        store.set(n, forKey: "length")
        load()
    }

    /// A new practice word, after one is over
    func newPractice() {
        store.removeObject(forKey: "practice.\(length).seed")
        store.removeObject(forKey: "practice.\(length).guesses")
        load()
    }

    /// Call when the app comes back: a new day brings a new daily word
    func refreshDay() {
        let today = Day.today()
        if today != day {
            day = today
            if mode == .daily { load() }
        }
    }

    private func load() {
        typed = ""
        message = nil
        let saved: [String]
        switch mode {
        case .daily:
            day = Day.today()
            game = try! WordrGame.daily(
                year: Int32(day.year), month: UInt32(day.month),
                day: UInt32(day.day), length: UInt32(length))
            saved = store.stringArray(forKey: dailyKey) ?? []
        case .practice:
            let seedKey = "practice.\(length).seed"
            let seed = store.string(forKey: seedKey).flatMap(UInt64.init)
                ?? UInt64.random(in: .min ... .max)
            store.set(String(seed), forKey: seedKey)
            game = try! WordrGame.random(length: UInt32(length), seed: seed)
            saved = store.stringArray(forKey: "practice.\(length).guesses") ?? []
        }
        // Restore by guessing the same words again
        for word in saved {
            _ = try? game.guess(word: word)
        }
        refresh()
    }

    private var dailyKey: String { "daily.\(length).\(day.key)" }

    // MARK: Typing

    func type(_ letter: String) {
        guard status == .playing, typed.count < length else { return }
        typed += letter
        message = nil
    }

    func deleteLetter() {
        guard status == .playing, !typed.isEmpty else { return }
        typed.removeLast()
        message = nil
    }

    func submit() {
        guard status == .playing else { return }
        guard typed.count == length else {
            refuse("Not enough letters")
            return
        }
        do {
            _ = try game.guess(word: typed)
        } catch GuessRefused.WrongLength(let expected) {
            refuse("The word has \(expected) letters")
            return
        } catch GuessRefused.NotAWord {
            refuse("Not in the word list")
            return
        } catch {
            return
        }
        typed = ""
        refresh()
        save()
    }

    private func refuse(_ text: String) {
        message = text
        shakes += 1
    }

    private func refresh() {
        rows = game.guesses()
        keys = game.keyboard()
        status = game.status()
    }

    private func save() {
        let words = rows.map(\.word)
        switch mode {
        case .daily:
            store.set(words, forKey: dailyKey)
            if status != .playing {
                var results = dailyResults
                results[day.key] = status == .won ? words.count : 0
                store.set(results, forKey: "results.\(length)")
                finishes += 1
            }
        case .practice:
            store.set(words, forKey: "practice.\(length).guesses")
        }
    }

    // MARK: Results

    private var dailyResults: [String: Int] {
        store.dictionary(forKey: "results.\(length)") as? [String: Int] ?? [:]
    }

    /// Daily results for the current length
    var stats: Stats {
        let results = dailyResults
        var s = Stats()
        s.played = results.count
        for guesses in results.values where guesses > 0 {
            s.solved += 1
            s.counts[guesses - 1] += 1
        }
        // The streak runs back from today, or from yesterday while today
        // is not played yet
        var d = results[day.key] == nil ? day.adding(days: -1) : day
        while let g = results[d.key], g > 0 {
            s.streak += 1
            d = d.adding(days: -1)
        }
        // Best: the longest run of solved, consecutive days
        var run = 0
        var previous: Day?
        for key in results.keys.sorted() {
            guard let g = results[key], g > 0, let d = Day(key: key) else {
                run = 0
                previous = nil
                continue
            }
            run = previous.map { $0.adding(days: 1) == d } == true ? run + 1 : 1
            previous = d
            s.best = max(s.best, run)
        }
        return s
    }

    /// The marks as shapes, to share without giving the word away
    var shareText: String {
        let title = mode == .daily
            ? "wordr \(day.key) · \(length) letters"
            : "wordr practice · \(length) letters"
        let score = status == .won ? "\(rows.count)/\(maxGuesses)" : "X/\(maxGuesses)"
        let grid = rows.map { row in
            row.marks.map { m in
                switch m {
                case .correct: "🟦"
                case .present: "🟡"
                case .absent: "⬜"
                }
            }.joined()
        }
        return ([title + " · " + score] + grid).joined(separator: "\n")
    }
}

extension Day {
    init?(key: String) {
        let parts = key.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }
}
