# wordr

A word-guessing game for iPhone and the web: find a hidden word of 4 to 7 letters in
6 guesses. After each guess, every letter is marked as in the right
place, elsewhere in the word, or not in it. There is a daily word (the
same for everyone on that date) and unlimited practice games.

**Play it in a browser:** https://kyclark.github.io/wordr/ (on an
iPhone, Share → Add to Home Screen keeps it with your apps).

This repository holds the rules and word lists, as a Rust library; the
Swift package that brings them to iOS (`ios/WordrCore`); the SwiftUI
app (`ios/Wordr`); and the web page (`web/`), which runs the same Rust
compiled to WebAssembly, so the daily word is the same in both.

## Running the web page

```
$ rustup target add wasm32-unknown-unknown
$ cargo install wasm-bindgen-cli --version 0.2.130 --locked
$ ./web/build.sh
$ python3 -m http.server 8080 -d web
```

Then open http://localhost:8080. The `wasm-bindgen-cli` version must
match the `wasm-bindgen` version in `Cargo.toml`. Every push to main
publishes the page to GitHub Pages.

## Try it in a terminal

```
$ cargo run --example play            # today's 5-letter word
$ cargo run --example play -- 7       # today's 7-letter word
$ cargo run --example play -- 6 any   # a random 6-letter word
```

`=` marks a letter in the right place, `+` one elsewhere in the word,
and `.` one that is not in it.

## Building for iOS

With Xcode installed:

```
$ rustup target add aarch64-apple-ios aarch64-apple-ios-sim
$ ./ios/build-xcframework.sh
```

This writes the Swift bindings and `WordrFFI.xcframework` into
`ios/WordrCore`, the Swift package the app uses. Run it again after
changing the Rust code or the word lists.

Then open `ios/Wordr/Wordr.xcodeproj` in Xcode and run it in a
simulator. To put it on an iPhone:

1. Xcode › Settings › Accounts: sign in with an Apple ID.
2. In the project, Wordr target › Signing & Capabilities: choose your
   team (a free "Personal Team" works). Ken's team is already set in
   the project. If Xcode says the bundle
   identifier is taken, change `io.github.kyclark.wordr` to something
   of your own.
3. Connect the iPhone, turn on Developer Mode on it (Settings › Privacy
   & Security), pick it as the destination, and Run.

With a free Apple ID the app stops opening after 7 days; run it from
Xcode again to renew it. A paid developer account makes that a year.
See `PUBLISHING.md` for sharing it more widely (TestFlight or the App
Store).

## Rules

- A guess must be a word of the right length from the allowed list.
  Refused guesses do not count.
- A letter guessed more times than the word has it is marked absent
  for the extra times.
- The daily word comes from the date alone, so every phone gets the same
  one. Each length goes through all of its answers before repeating
  (about 4 to 7 years).

## Word lists

From the English Speller Database (SCOWL) by Kevin Atkinson; see
`words/README.md` for how they were made and `words/SCOWL-COPYRIGHT` for
its notice.

## License

The code is under the BSD 3-Clause License (`LICENSE`). The word lists
carry the ESDB notice in `words/SCOWL-COPYRIGHT`.

## Author

Ken Youens-Clark <kyclark@gmail.com>
