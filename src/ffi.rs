//! What the iOS app sees, through UniFFI. It wraps `Game` in the types
//! UniFFI supports (u32 for lengths, String for letters) and adds nothing
//! to the rules.
//!
//! The app keeps a game by saving its length, its date or seed, and the
//! words guessed; it gets it back by making the same game and guessing
//! them again.

use crate::{Game, GuessError, MAX_GUESSES, MAX_LEN, MIN_LEN, Mark, Status};
use std::{
    collections::HashMap,
    sync::{Arc, Mutex},
};

/// One guess and its marks
#[derive(Debug, Clone, PartialEq, uniffi::Record)]
pub struct GuessRow {
    pub word: String,
    pub marks: Vec<Mark>,
}

/// Why a game could not be made
#[derive(Debug, Clone, PartialEq, thiserror::Error, uniffi::Error)]
pub enum SetupError {
    #[error("Words have {min} to {max} letters", min = MIN_LEN, max = MAX_LEN)]
    BadLength,
    #[error("Not a date")]
    BadDate,
}

/// Why a guess was refused; it does not count
#[derive(Debug, Clone, PartialEq, thiserror::Error, uniffi::Error)]
pub enum GuessRefused {
    #[error("The word has {expected} letters")]
    WrongLength { expected: u32 },
    #[error("Not in the word list")]
    NotAWord,
    #[error("The game is over")]
    GameOver,
}

impl From<GuessError> for GuessRefused {
    fn from(e: GuessError) -> Self {
        match e {
            GuessError::WrongLength { expected } => GuessRefused::WrongLength {
                expected: expected as u32,
            },
            GuessError::NotAWord => GuessRefused::NotAWord,
            GuessError::GameOver => GuessRefused::GameOver,
        }
    }
}

/// A game, shared with Swift (which may call it from any thread)
#[derive(uniffi::Object)]
pub struct WordrGame(Mutex<Game>);

#[uniffi::export]
impl WordrGame {
    /// The day's game; pass the phone's local date
    #[uniffi::constructor]
    pub fn daily(
        year: i32,
        month: u32,
        day: u32,
        length: u32,
    ) -> Result<Arc<Self>, SetupError> {
        let len = check_length(length)?;
        Game::daily(year, month, day, len)
            .map(|g| Arc::new(WordrGame(Mutex::new(g))))
            .ok_or(SetupError::BadDate)
    }

    /// A practice game; pass a random seed (and save it to restore)
    #[uniffi::constructor]
    pub fn random(length: u32, seed: u64) -> Result<Arc<Self>, SetupError> {
        let len = check_length(length)?;
        let game = Game::random(len, seed).ok_or(SetupError::BadLength)?;
        Ok(Arc::new(WordrGame(Mutex::new(game))))
    }

    pub fn guess(&self, word: String) -> Result<Vec<Mark>, GuessRefused> {
        Ok(self.game().guess(&word)?)
    }

    pub fn status(&self) -> Status {
        self.game().status()
    }

    pub fn guesses(&self) -> Vec<GuessRow> {
        self.game()
            .guesses()
            .iter()
            .map(|(word, marks)| GuessRow {
                word: word.clone(),
                marks: marks.clone(),
            })
            .collect()
    }

    /// The best mark of each guessed letter, by letter
    pub fn keyboard(&self) -> HashMap<String, Mark> {
        self.game()
            .keyboard()
            .into_iter()
            .map(|(c, m)| (c.to_string(), m))
            .collect()
    }

    pub fn length(&self) -> u32 {
        self.game().len() as u32
    }

    /// Show it only once the game is over
    pub fn answer(&self) -> String {
        self.game().answer().to_string()
    }
}

impl WordrGame {
    fn game(&self) -> std::sync::MutexGuard<'_, Game> {
        // A panic while locked cannot leave a Game half-changed
        self.0.lock().unwrap_or_else(|e| e.into_inner())
    }
}

fn check_length(length: u32) -> Result<usize, SetupError> {
    let len = length as usize;
    (MIN_LEN..=MAX_LEN)
        .contains(&len)
        .then_some(len)
        .ok_or(SetupError::BadLength)
}

#[uniffi::export]
pub fn min_length() -> u32 {
    MIN_LEN as u32
}

#[uniffi::export]
pub fn max_length() -> u32 {
    MAX_LEN as u32
}

#[uniffi::export]
pub fn max_guesses() -> u32 {
    MAX_GUESSES as u32
}

/// The word lists' copyright notice, which the app must show in full
#[uniffi::export]
pub fn word_list_notice() -> String {
    include_str!("../words/SCOWL-COPYRIGHT").to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_ffi_game() {
        let g = WordrGame::daily(2026, 12, 10, 5).unwrap();
        assert_eq!((g.length(), g.status()), (5, Status::Playing));
        assert_eq!(
            g.guess("toolong".into()),
            Err(GuessRefused::WrongLength { expected: 5 })
        );
        assert_eq!(g.guess("xqzvw".into()), Err(GuessRefused::NotAWord));
        let marks = g.guess("Shirt".into()).unwrap();
        assert_eq!(marks.len(), 5);
        assert_eq!(
            g.guesses(),
            [GuessRow {
                word: "shirt".into(),
                marks
            }]
        );
        assert_eq!(g.keyboard()["s"], Mark::Correct);
        g.guess(g.answer()).unwrap();
        assert_eq!(g.status(), Status::Won);
        assert_eq!(g.guess("shirk".into()), Err(GuessRefused::GameOver));
    }

    #[test]
    fn test_ffi_setup_errors() {
        assert!(matches!(
            WordrGame::daily(2026, 12, 10, 3),
            Err(SetupError::BadLength)
        ));
        assert!(matches!(
            WordrGame::daily(2026, 2, 30, 5),
            Err(SetupError::BadDate)
        ));
        assert!(matches!(
            WordrGame::random(8, 1),
            Err(SetupError::BadLength)
        ));
        let a = WordrGame::random(7, 99).unwrap().answer();
        assert_eq!(a, WordrGame::random(7, 99).unwrap().answer());
        assert_eq!((min_length(), max_length(), max_guesses()), (4, 7, 6));
        assert!(word_list_notice().starts_with("Copyright 2000-2026 by Kevin"));
    }

    // Saving and restoring: the same game, guessed again, ends up the same
    #[test]
    fn test_restore_by_replay() {
        let g = WordrGame::random(6, 7).unwrap();
        g.guess("planet".into()).unwrap();
        g.guess("orange".into()).unwrap();
        let saved: Vec<String> =
            g.guesses().into_iter().map(|row| row.word).collect();
        let back = WordrGame::random(6, 7).unwrap();
        for word in saved {
            back.guess(word).unwrap();
        }
        assert_eq!(back.guesses(), g.guesses());
        assert_eq!(back.keyboard(), g.keyboard());
    }
}
