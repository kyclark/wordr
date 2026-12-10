//! The rules and word lists of wordr, a word-guessing game: find a hidden
//! word of 4 to 7 letters in 6 guesses. After each guess, every letter is
//! marked as in the right place, elsewhere in the word, or absent.
//!
//! This crate has no user interface; the iOS app calls it through UniFFI
//! (`ffi.rs`) and the web page through WebAssembly (`wasm.rs`).

mod ffi;
#[cfg(target_arch = "wasm32")]
mod wasm;
mod words;

use std::{collections::BTreeMap, fmt};

pub use ffi::{GuessRefused, GuessRow, SetupError, WordrGame};
pub use words::{answer_count, is_allowed};

uniffi::setup_scaffolding!();

/// The shortest and longest words
pub const MIN_LEN: usize = 4;
pub const MAX_LEN: usize = 7;
/// Guesses allowed in one game, at every length
pub const MAX_GUESSES: usize = 6;

/// What a guess shows about one letter. Better marks compare greater, so
/// a key on the keyboard shows the best mark its letter has had.
#[derive(
    Clone, Copy, Debug, PartialEq, Eq, PartialOrd, Ord, Hash, uniffi::Enum,
)]
pub enum Mark {
    /// Not in the word (or not as many times as guessed)
    Absent,
    /// In the word, but elsewhere
    Present,
    /// In this place
    Correct,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, uniffi::Enum)]
pub enum Status {
    Playing,
    Won,
    Lost,
}

/// Why a guess was refused. A refused guess does not count.
#[derive(Clone, Debug, PartialEq, Eq)]
pub enum GuessError {
    WrongLength { expected: usize },
    NotAWord,
    GameOver,
}

impl fmt::Display for GuessError {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        match self {
            GuessError::WrongLength { expected } => {
                write!(f, "The word has {expected} letters")
            }
            GuessError::NotAWord => write!(f, "Not in the word list"),
            GuessError::GameOver => write!(f, "The game is over"),
        }
    }
}

impl std::error::Error for GuessError {}

// --------------------------------------------------
/// Marks each letter of `guess` against `answer`; both are lowercase and
/// of the same length. A letter guessed more times than the answer has it
/// is marked absent for the extra times: right places first, then from
/// the left.
pub fn score(guess: &str, answer: &str) -> Vec<Mark> {
    let guess: Vec<char> = guess.chars().collect();
    let answer: Vec<char> = answer.chars().collect();
    assert_eq!(guess.len(), answer.len(), "guess and answer lengths");

    let mut marks = vec![Mark::Absent; guess.len()];
    // Answer letters not matched in place, still available for "Present"
    let mut unmatched: BTreeMap<char, usize> = BTreeMap::new();
    for (i, (&g, &a)) in guess.iter().zip(&answer).enumerate() {
        if g == a {
            marks[i] = Mark::Correct;
        } else {
            *unmatched.entry(a).or_default() += 1;
        }
    }
    for (i, g) in guess.iter().enumerate() {
        if marks[i] == Mark::Correct {
            continue;
        }
        if let Some(n) = unmatched.get_mut(g).filter(|n| **n > 0) {
            *n -= 1;
            marks[i] = Mark::Present;
        }
    }
    marks
}

// --------------------------------------------------
/// One game
#[derive(Clone, Debug)]
pub struct Game {
    answer: String,
    guesses: Vec<(String, Vec<Mark>)>,
}

impl Game {
    /// A game for a word of the answer list or not, as given (lowercased)
    pub fn new(answer: &str) -> Game {
        Game {
            answer: answer.to_lowercase(),
            guesses: vec![],
        }
    }

    /// The day's game for a word length: the same word for everyone on
    /// that date, and no word again until every answer of that length has
    /// been used. `None` if the length or the date is not valid.
    pub fn daily(year: i32, month: u32, day: u32, len: usize) -> Option<Game> {
        let day = days_since_epoch(year, month, day)?;
        let word = words::daily_answer(len, day)?;
        Some(Game::new(word))
    }

    /// A game with a word chosen from `seed`; the app passes a random one
    pub fn random(len: usize, seed: u64) -> Option<Game> {
        words::random_answer(len, seed).map(Game::new)
    }

    pub fn len(&self) -> usize {
        self.answer.chars().count()
    }

    pub fn is_empty(&self) -> bool {
        self.guesses.is_empty()
    }

    /// The answer; a UI shows it only once the game is over
    pub fn answer(&self) -> &str {
        &self.answer
    }

    /// The guesses so far, with their marks
    pub fn guesses(&self) -> &[(String, Vec<Mark>)] {
        &self.guesses
    }

    pub fn status(&self) -> Status {
        if self.guesses.last().is_some_and(|(g, _)| *g == self.answer) {
            Status::Won
        } else if self.guesses.len() >= MAX_GUESSES {
            Status::Lost
        } else {
            Status::Playing
        }
    }

    /// Takes a guess; case does not matter. A word must be in the list of
    /// allowed guesses (or be the answer).
    pub fn guess(&mut self, word: &str) -> Result<Vec<Mark>, GuessError> {
        if self.status() != Status::Playing {
            return Err(GuessError::GameOver);
        }
        let word = word.trim().to_lowercase();
        if word.chars().count() != self.len() {
            return Err(GuessError::WrongLength {
                expected: self.len(),
            });
        }
        if word != self.answer && !is_allowed(&word) {
            return Err(GuessError::NotAWord);
        }
        let marks = score(&word, &self.answer);
        self.guesses.push((word, marks.clone()));
        Ok(marks)
    }

    /// The best mark each guessed letter has had, for the keyboard
    pub fn keyboard(&self) -> BTreeMap<char, Mark> {
        let mut keys: BTreeMap<char, Mark> = BTreeMap::new();
        for (word, marks) in &self.guesses {
            for (c, &m) in word.chars().zip(marks) {
                let best = keys.entry(c).or_insert(m);
                *best = (*best).max(m);
            }
        }
        keys
    }
}

// --------------------------------------------------
/// Days from 2026-01-01 to the date (negative before it), or `None` for
/// a date that does not exist. Howard Hinnant's days_from_civil.
fn days_since_epoch(year: i32, month: u32, day: u32) -> Option<i64> {
    if !(1..=12).contains(&month) || day < 1 || day > days_in(year, month) {
        return None;
    }
    let days = |y: i64, m: i64, d: i64| {
        let y = if m <= 2 { y - 1 } else { y };
        let era = y.div_euclid(400);
        let yoe = y - era * 400;
        let mp = (m + 9) % 12;
        let doy = (153 * mp + 2) / 5 + d - 1;
        let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
        era * 146_097 + doe
    };
    Some(days(year.into(), month.into(), day.into()) - days(2026, 1, 1))
}

fn days_in(year: i32, month: u32) -> u32 {
    match month {
        2 if (year % 4 == 0 && year % 100 != 0) || year % 400 == 0 => 29,
        2 => 28,
        4 | 6 | 9 | 11 => 30,
        _ => 31,
    }
}

// --------------------------------------------------
#[cfg(test)]
mod tests {
    use super::Mark::{Absent as A, Correct as C, Present as P};
    use super::*;

    #[test]
    fn test_score() {
        assert_eq!(score("crane", "crane"), [C, C, C, C, C]);
        assert_eq!(score("stomp", "crane"), [A, A, A, A, A]);
        assert_eq!(score("nacre", "crane"), [P, P, P, P, C]);
        // An answer's letter is used once: one "e" in "abide"
        assert_eq!(score("speed", "abide"), [A, A, P, A, P]);
        // The letter in place counts first, even when guessed later
        assert_eq!(score("eerie", "abide"), [A, A, A, P, C]);
        // Two "l"s in the answer, three guessed: the one in place, then
        // the first other one; the third is absent
        assert_eq!(score("lolly", "allow"), [P, P, C, A, A]);
        assert_eq!(score("level", "lever"), [C, C, C, C, A]);
    }

    #[test]
    fn test_game_won() {
        let mut g = Game::new("Crane");
        assert_eq!((g.len(), g.status()), (5, Status::Playing));
        assert_eq!(g.guess("slate").unwrap(), [A, A, C, A, C]);
        assert_eq!(g.guess("CRANE").unwrap(), [C; 5]);
        assert_eq!(g.status(), Status::Won);
        assert_eq!(g.guess("crane"), Err(GuessError::GameOver));
        assert_eq!(g.guesses().len(), 2);
    }

    #[test]
    fn test_game_lost() {
        let mut g = Game::new("crane");
        for _ in 0..MAX_GUESSES {
            g.guess("slate").unwrap();
        }
        assert_eq!(g.status(), Status::Lost);
        assert_eq!(g.guess("crane"), Err(GuessError::GameOver));
    }

    #[test]
    fn test_refused_guesses_do_not_count() {
        let mut g = Game::new("crane");
        assert_eq!(
            g.guess("cranes"),
            Err(GuessError::WrongLength { expected: 5 })
        );
        assert_eq!(g.guess("xqzvw"), Err(GuessError::NotAWord));
        assert!(g.is_empty());
        // The answer is accepted even if not in the list
        let mut g = Game::new("qwxyz");
        assert_eq!(g.guess("qwxyz").unwrap(), [C; 5]);
    }

    #[test]
    fn test_keyboard() {
        let mut g = Game::new("crane");
        g.guess("nacre").unwrap();
        g.guess("slate").unwrap();
        let keys = g.keyboard();
        assert_eq!(keys[&'a'], C); // Present, then Correct
        assert_eq!(keys[&'n'], P);
        assert_eq!(keys[&'s'], A);
        assert_eq!(keys.get(&'z'), None);
    }

    #[test]
    fn test_days_since_epoch() {
        assert_eq!(days_since_epoch(2026, 1, 1), Some(0));
        assert_eq!(days_since_epoch(2026, 12, 10), Some(343));
        assert_eq!(days_since_epoch(2025, 12, 31), Some(-1));
        assert_eq!(days_since_epoch(2028, 2, 29), Some(789));
        assert_eq!(days_since_epoch(2027, 1, 1), Some(365));
        assert_eq!(days_since_epoch(2026, 2, 29), None);
        assert_eq!(days_since_epoch(2026, 13, 1), None);
        assert_eq!(days_since_epoch(2026, 4, 31), None);
        assert_eq!(days_since_epoch(2026, 1, 0), None);
    }

    #[test]
    fn test_daily() {
        for len in MIN_LEN..=MAX_LEN {
            let a = Game::daily(2026, 12, 10, len).unwrap();
            let b = Game::daily(2026, 12, 10, len).unwrap();
            assert_eq!(a.answer(), b.answer());
            assert_eq!(a.len(), len);
            let next = Game::daily(2026, 12, 11, len).unwrap();
            assert_ne!(a.answer(), next.answer());
        }
        assert!(Game::daily(2026, 12, 10, 3).is_none());
        assert!(Game::daily(2026, 12, 10, 8).is_none());
        assert!(Game::daily(2026, 2, 30, 5).is_none());
    }

    // The daily words must not change by accident (a new word list or
    // shuffle changes them, on both phones only once both update). If
    // this fails after a deliberate change, update the words here.
    #[test]
    fn test_daily_words_fixed() {
        let words = |y, m, d| -> Vec<String> {
            (MIN_LEN..=MAX_LEN)
                .map(|len| Game::daily(y, m, d, len).unwrap().answer().into())
                .collect()
        };
        assert_eq!(words(2026, 12, 10), ["pole", "shirk", "syntax", "majesty"]);
        assert_eq!(words(2027, 6, 1), ["mitt", "pasta", "redraw", "dignity"]);
    }

    // Every answer once before any repeats
    #[test]
    fn test_daily_no_repeats() {
        for len in MIN_LEN..=MAX_LEN {
            let n = answer_count(len).unwrap() as i64;
            let words: std::collections::BTreeSet<_> = (0..n)
                .map(|d| words::daily_answer(len, d).unwrap())
                .collect();
            assert_eq!(words.len() as i64, n);
            assert_eq!(
                words::daily_answer(len, 0),
                words::daily_answer(len, n)
            );
        }
    }

    #[test]
    fn test_random() {
        let a = Game::random(6, 42).unwrap();
        assert_eq!(a.answer(), Game::random(6, 42).unwrap().answer());
        assert_eq!(a.len(), 6);
        let picked: std::collections::BTreeSet<_> = (0..50)
            .map(|s| Game::random(5, s).unwrap().answer().to_string())
            .collect();
        assert!(picked.len() > 40);
        assert!(Game::random(9, 1).is_none());
    }
}
