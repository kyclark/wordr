# wordr

Rules and word lists for a word-guessing game for iPhone, written for
the user's wife. The Rust library (`src/`) is called from a SwiftUI app
through UniFFI (the app itself is not written yet).

## Decisions (the user's)

- Original game with the same mechanics as the well-known one, NOT a
  copy: its own name and look, no NYT branding, colors, or answer list.
- Rust core + SwiftUI. A daily word plus unlimited games. Word lengths
  4 to 7, chosen by the player; 6 guesses at every length.
- Personal use: installed from Xcode, not the App Store. `publish =
  false`. License BSD-3-Clause (the word lists carry their own notice).

## Behavior

- `score()` marks letters; a letter in place is matched first, then
  others from the left, each answer letter used once.
- `Game::daily(year, month, day, len)` takes the phone's local date.
  The day is counted from 2026-01-01; each length's answers are
  shuffled once with the crate's own SplitMix64 (never `rand`, whose
  output may change between versions) and used in that order.
  `test_daily_words_fixed` pins real days' words: if it fails, the
  daily words changed for everyone.
- `Game::random(len, seed)`: the app passes a random seed.
- Refused guesses (wrong length, not a word, game over) do not count.

## Swift

- `src/ffi.rs` is all Swift sees: `WordrGame` (daily/random
  constructors, guess, status, guesses, keyboard, answer) with UniFFI
  types (u32, String). Keep rules out of it; they belong in `lib.rs`.
- The app saves a game as its length, date or seed, and the words
  guessed, and restores it by guessing them again
  (`test_restore_by_replay`).
- `ios/build-xcframework.sh` (needs Xcode and the Rust targets
  aarch64-apple-ios and aarch64-apple-ios-sim) writes the Swift
  bindings and `WordrFFI.xcframework` into the Swift package
  `ios/WordrCore`. Both are generated and git-ignored: rerun it after
  any change to `src/` or `words/`.
- Swift tests (`ios/WordrCore/Tests`) check that Swift reaches Rust;
  after the build script, run them in a simulator with
  `xcodebuild test -scheme WordrCore -destination 'platform=iOS Simulator,name=iPhone 17'`
  from `ios/WordrCore`. CI does not run them.
- The `uniffi-bindgen` binary needs `--features bindgen`, so CI and
  `cargo test` do not build it.

## Word lists

`words/` holds the generated lists; `tools/make-words.py` makes them
from downloaded ESDB (SCOWL) and LDNOOBW lists, which are not kept here.
Read `words/README.md` before changing them. Keep `words/SCOWL-COPYRIGHT`
with any copy of the lists, including in the app (an About screen). Do
not run code from the downloaded sources; the script only reads them.

## Development

- `cargo test`; `cargo run --example play` to play in a terminal;
  `cargo run --example daily YEAR MONTH DAY` prints a day's words
  (spoilers).
- Run `cargo fmt` (80 columns) and
  `cargo clippy --all-targets -- -D warnings` before committing.
- `.gitattributes` keeps `words/` byte for byte on any checkout.
- CI (`.github/workflows/ci.yml`): fmt, tests, clippy, and the
  examples, on Linux only (the user's choice: macOS runners are scarce
  and costly on a private repository). The iOS build and Swift tests
  are run locally.
