# wordr

Rules and word lists for a word-guessing game for iPhone and the web,
written for the user's wife. The Rust library (`src/`) is called from the
SwiftUI app (`ios/Wordr`) through UniFFI (`ios/WordrCore`), and from the
web page (`web/`) through WebAssembly (`src/wasm.rs`).

## Decisions (the user's)

- Original game with the same mechanics as the well-known one, NOT a
  copy: its own name and look, no NYT branding, colors, or answer list.
- Rust core + SwiftUI. A daily word plus unlimited games. Word lengths
  4 to 7, chosen by the player; 6 guesses at every length.
- Personal use: installed from Xcode, not the App Store. `publish =
  false`. License BSD-3-Clause (the word lists carry their own notice).
- 2026-12-10: the repository is public, and the web version is on
  GitHub Pages (https://kyclark.github.io/wordr/), so she can play in a
  browser without a paid Apple account. Both the user's choice.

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

## The app (`ios/Wordr`)

- The design, "Ink & Marigold", was approved on a design canvas: cool
  light ground, indigo #3A43A8 for the right place (a square tile),
  marigold #F0B429 for elsewhere (a round tile), faded grey for absent.
  Shapes as well as colours tell the marks apart. Light mode only for
  now. Colours are in `Theme.swift`.
- `GameModel.swift` drives a `WordrGame`, saves guesses in UserDefaults
  (keys listed in its doc comment), and keeps daily results per length
  for the stats. The rules stay in Rust.
- `Wordr.xcodeproj` was written by hand, with a folder-synchronised
  group: new files in `ios/Wordr/Wordr/` join the target by
  themselves. It links the local package `../WordrCore`.
- The icon is drawn by `tools/make-icon.py`.
- Debug builds take `-show result` or `-show about` as launch
  arguments, to open a sheet for screenshots.
- Build for the simulator: from `ios/Wordr`,
  `xcodebuild build -project Wordr.xcodeproj -scheme Wordr -destination 'platform=iOS Simulator,name=iPhone 17'`.
  The user's team ID is committed in the project (their choice), so
  signing works on a fresh checkout.

## The web page (`web/`)

- `src/wasm.rs` (wasm32 only) wraps `Game` for wasm-bindgen as
  `WebGame`; marks travel as letters c/p/a. Refusals throw with
  `GuessError`'s Display text. Keep rules out of it, as with `ffi.rs`.
- `web/index.html` is one file (CSS, HTML, a JS module) ported from the
  SwiftUI views: same layout, colours, messages, stats and share text.
  It saves to localStorage under the app's UserDefaults keys prefixed
  `wordr.`. `window.wordrDebug` exposes the game for tests.
- `web/build.sh` builds `web/pkg/` (git-ignored) with the `web` cargo
  profile (size-optimised; `release` is left alone for iOS).
  `wasm-bindgen` is pinned `=0.2.130`; the CLI must match.
- Icons in `web/` are resized from the app icon; `manifest.webmanifest`
  and the apple-* meta tags make Add to Home Screen work.
- Links to https://kyclark.github.io/ and its Games page (the user's
  request).
- `.github/workflows/pages.yml` publishes on every push to main.
- Checking it: serve `web/` on port 8080 (8000 is taken by Docker on
  the user's Mac); headless Chrome with `--remote-debugging-port` and a
  small Node script over the DevTools protocol can type, tap and read
  `wordrDebug`. Do not show the user the daily answer (screenshots of
  a solved daily game show it).

## Publishing

Not decided. `PUBLISHING.md` holds the notes: free vs. paid Apple
accounts, TestFlight, the App Store review risk (copycat rules), and a
checklist (privacy policy, encryption setting, acknowledgements
including UniFFI's MPL-2.0, screenshots, name check, EU trader status).
Do not submit anything to Apple without the user's go-ahead.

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
- CI (`.github/workflows/ci.yml`): fmt, tests, clippy (also for
  wasm32), and the examples, on Linux only (the user's choice: macOS runners are scarce
  and costly on a private repository). The iOS build and Swift tests
  are run locally.
