//! What the web page (`web/`) calls, through wasm-bindgen. Like `ffi.rs`
//! for Swift, it only carries the rules in `lib.rs` across: marks travel
//! as letters, `c` (right place), `p` (elsewhere), `a` (absent).

use crate::{Game, GuessError, MAX_GUESSES, MAX_LEN, MIN_LEN, Mark, Status};
use wasm_bindgen::prelude::*;

fn mark_letter(m: Mark) -> char {
    match m {
        Mark::Correct => 'c',
        Mark::Present => 'p',
        Mark::Absent => 'a',
    }
}

fn marks(ms: &[Mark]) -> String {
    ms.iter().copied().map(mark_letter).collect()
}

/// One game
#[wasm_bindgen]
pub struct WebGame(Game);

#[wasm_bindgen]
impl WebGame {
    /// The day's game for a length, from the player's local date
    pub fn daily(
        year: i32,
        month: u32,
        day: u32,
        length: u32,
    ) -> Result<WebGame, JsError> {
        Game::daily(year, month, day, length as usize)
            .map(WebGame)
            .ok_or_else(|| JsError::new("no daily game for that date"))
    }

    /// A practice game from a seed (a BigInt)
    pub fn random(length: u32, seed: u64) -> Result<WebGame, JsError> {
        Game::random(length as usize, seed)
            .map(WebGame)
            .ok_or_else(|| JsError::new("no game of that length"))
    }

    /// Takes a guess and returns its marks. A refused guess throws an
    /// error whose message is for the player, e.g. "Not in the word
    /// list"; it does not count.
    pub fn guess(&mut self, word: &str) -> Result<String, JsError> {
        self.0
            .guess(word)
            .map(|m| marks(&m))
            .map_err(|e: GuessError| JsError::new(&e.to_string()))
    }

    /// "playing", "won" or "lost"
    pub fn status(&self) -> String {
        match self.0.status() {
            Status::Playing => "playing",
            Status::Won => "won",
            Status::Lost => "lost",
        }
        .into()
    }

    /// The words guessed so far
    pub fn words(&self) -> Vec<String> {
        self.0.guesses().iter().map(|(w, _)| w.clone()).collect()
    }

    /// Each guess's marks, in the order of `words`
    pub fn marks(&self) -> Vec<String> {
        self.0.guesses().iter().map(|(_, m)| marks(m)).collect()
    }

    /// The best mark of every letter guessed, as letter and mark pairs:
    /// "ec", "ta", …
    pub fn keyboard(&self) -> Vec<String> {
        self.0
            .keyboard()
            .into_iter()
            .map(|(c, m)| format!("{c}{}", mark_letter(m)))
            .collect()
    }

    pub fn length(&self) -> u32 {
        self.0.len() as u32
    }

    /// The answer: show it only once the game is over
    pub fn answer(&self) -> String {
        self.0.answer().into()
    }
}

#[wasm_bindgen(js_name = minLength)]
pub fn min_length() -> u32 {
    MIN_LEN as u32
}

#[wasm_bindgen(js_name = maxLength)]
pub fn max_length() -> u32 {
    MAX_LEN as u32
}

#[wasm_bindgen(js_name = maxGuesses)]
pub fn max_guesses() -> u32 {
    MAX_GUESSES as u32
}

/// The word lists' copyright notice, as written
#[wasm_bindgen(js_name = wordListNotice)]
pub fn word_list_notice() -> String {
    crate::ffi::word_list_notice()
}
