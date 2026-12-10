//! The word lists, built into the library from `words/` (see
//! `words/README.md`), and the choice of answers.

use crate::{MAX_LEN, MIN_LEN};
use std::sync::OnceLock;

const ANSWERS: [&str; 4] = [
    include_str!("../words/answers-4.txt"),
    include_str!("../words/answers-5.txt"),
    include_str!("../words/answers-6.txt"),
    include_str!("../words/answers-7.txt"),
];

const ALLOWED: [&str; 4] = [
    include_str!("../words/allowed-4.txt"),
    include_str!("../words/allowed-5.txt"),
    include_str!("../words/allowed-6.txt"),
    include_str!("../words/allowed-7.txt"),
];

/// The index of a length's lists
fn slot(len: usize) -> Option<usize> {
    (MIN_LEN..=MAX_LEN).contains(&len).then(|| len - MIN_LEN)
}

/// A length's answers, in the fixed order daily puzzles use them
fn shuffled(len: usize) -> Option<&'static [&'static str]> {
    static LISTS: OnceLock<Vec<Vec<&'static str>>> = OnceLock::new();
    let lists = LISTS.get_or_init(|| {
        ANSWERS
            .iter()
            .enumerate()
            .map(|(i, text)| {
                let mut words: Vec<_> = text.lines().collect();
                // Fisher-Yates with our own generator, so the order never
                // changes with a dependency's version
                let mut rng = SplitMix64(0x5752_4f44_5200_0000 + i as u64);
                for j in (1..words.len()).rev() {
                    words.swap(j, rng.below(j + 1));
                }
                words
            })
            .collect()
    });
    slot(len).map(|i| lists[i].as_slice())
}

/// How many answers a length has
pub fn answer_count(len: usize) -> Option<usize> {
    shuffled(len).map(<[_]>::len)
}

/// Whether a word (lowercase) may be guessed
pub fn is_allowed(word: &str) -> bool {
    static LISTS: OnceLock<Vec<Vec<&'static str>>> = OnceLock::new();
    // The lists are sorted, one word per line
    let lists = LISTS.get_or_init(|| {
        ALLOWED.iter().map(|text| text.lines().collect()).collect()
    });
    slot(word.chars().count())
        .is_some_and(|i| lists[i].binary_search(&word).is_ok())
}

/// The answer for a day (counted from 2026-01-01). Every answer comes up
/// once before any comes up again.
pub(crate) fn daily_answer(len: usize, day: i64) -> Option<&'static str> {
    let words = shuffled(len)?;
    Some(words[day.rem_euclid(words.len() as i64) as usize])
}

/// An answer chosen from a seed
pub(crate) fn random_answer(len: usize, seed: u64) -> Option<&'static str> {
    let words = shuffled(len)?;
    Some(words[SplitMix64(seed).below(words.len())])
}

/// A small, fixed random number generator (SplitMix64). Its output must
/// never change: it decides every day's word.
struct SplitMix64(u64);

impl SplitMix64 {
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_add(0x9e37_79b9_7f4a_7c15);
        let mut z = self.0;
        z = (z ^ (z >> 30)).wrapping_mul(0xbf58_476d_1ce4_e5b9);
        z = (z ^ (z >> 27)).wrapping_mul(0x94d0_49bb_1331_11eb);
        z ^ (z >> 31)
    }

    /// A number below `n` (n > 0); the bias is negligible for word lists
    fn below(&mut self, n: usize) -> usize {
        (self.next() % n as u64) as usize
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_lists() {
        for len in MIN_LEN..=MAX_LEN {
            let i = slot(len).unwrap();
            for (name, text) in
                [("answers", ANSWERS[i]), ("allowed", ALLOWED[i])]
            {
                let words: Vec<_> = text.lines().collect();
                assert!(words.len() > 1000, "{name}-{len}");
                assert!(
                    words.windows(2).all(|w| w[0] < w[1]),
                    "{name}-{len} sorted and distinct"
                );
                assert!(words.iter().all(|w| {
                    w.len() == len && w.bytes().all(|b| b.is_ascii_lowercase())
                }));
            }
            // Every answer can be guessed
            for word in ANSWERS[i].lines() {
                assert!(is_allowed(word), "{word}");
            }
        }
        assert!(is_allowed("crane"));
        assert!(!is_allowed("xqzvw"));
        assert!(!is_allowed("Crane"));
        assert!(!is_allowed("cat"));
    }

    // SplitMix64's published output for seed 1234567, so the daily words
    // cannot change by accident.
    #[test]
    fn test_splitmix64() {
        let mut rng = SplitMix64(1234567);
        let got: Vec<u64> = (0..3).map(|_| rng.next()).collect();
        assert_eq!(
            got,
            [
                6457827717110365317,
                3203168211198807973,
                9817491932198370423
            ]
        );
    }
}
