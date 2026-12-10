// Checks that Swift reaches the Rust library: run in a simulator with
//   xcodebuild test -scheme WordrCore -destination 'platform=iOS Simulator,name=iPhone 17'
import Testing
@testable import WordrCore

@Test func limits() {
    #expect(minLength() == 4)
    #expect(maxLength() == 7)
    #expect(maxGuesses() == 6)
}

@Test func dailyWordIsFixed() throws {
    // The same words as test_daily_words_fixed in src/lib.rs
    let game = try WordrGame.daily(year: 2026, month: 12, day: 10, length: 5)
    #expect(game.answer() == "shirk")
    #expect(game.length() == 5)
}

@Test func playAGame() throws {
    let game = try WordrGame.daily(year: 2026, month: 12, day: 10, length: 5)
    #expect(try game.guess(word: "Shirt") == [.correct, .correct, .correct, .correct, .absent])
    #expect(game.keyboard()["t"] == .absent)
    #expect(game.status() == .playing)
    _ = try game.guess(word: "shirk")
    #expect(game.status() == .won)
    #expect(game.guesses().map(\.word) == ["shirt", "shirk"])
}

@Test func refusedGuesses() throws {
    let game = try WordrGame.random(length: 6, seed: 1)
    #expect(throws: GuessRefused.WrongLength(expected: 6)) {
        try game.guess(word: "short")
    }
    #expect(throws: GuessRefused.NotAWord) {
        try game.guess(word: "xqzvwy")
    }
    #expect(game.guesses().isEmpty)
}

@Test func badSetup() {
    #expect(throws: SetupError.BadLength) {
        try WordrGame.random(length: 8, seed: 1)
    }
    #expect(throws: SetupError.BadDate) {
        try WordrGame.daily(year: 2026, month: 2, day: 30, length: 5)
    }
}
