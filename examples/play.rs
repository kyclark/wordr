//! Plays wordr in a terminal, to try the rules before the iOS app exists.
//!
//!     cargo run --example play            today's 5-letter word
//!     cargo run --example play -- 6       today's 6-letter word
//!     cargo run --example play -- 6 any   a random 6-letter word
//!
//! Marks: "=" right place, "+" elsewhere in the word, "." absent.
use std::io::{self, BufRead, Write};
use std::time::{SystemTime, UNIX_EPOCH};
use wordr::{Game, Mark, Status};

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let len: usize = args.first().map_or(5, |a| a.parse().expect("a length"));
    let mut game = if args.get(1).is_some_and(|a| a == "any") {
        let seed = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap()
            .as_nanos() as u64;
        Game::random(len, seed)
    } else {
        let (y, m, d) = today_utc();
        Game::daily(y, m, d, len)
    }
    .expect("a length of 4 to 7");

    println!(
        "{len} letters, {} guesses. Marks: = right place, + elsewhere, . absent",
        wordr::MAX_GUESSES
    );
    let stdin = io::stdin();
    let mut lines = stdin.lock().lines();
    while game.status() == Status::Playing {
        print!("Guess {}: ", game.guesses().len() + 1);
        io::stdout().flush().unwrap();
        let Some(Ok(line)) = lines.next() else { break };
        match game.guess(&line) {
            Ok(marks) => {
                let shown: String = marks
                    .iter()
                    .map(|m| match m {
                        Mark::Correct => '=',
                        Mark::Present => '+',
                        Mark::Absent => '.',
                    })
                    .collect();
                println!("         {shown}");
            }
            Err(e) => println!("{e}"),
        }
    }
    match game.status() {
        Status::Won => println!("Got it in {}!", game.guesses().len()),
        _ => println!("The word was \"{}\".", game.answer()),
    }
}

/// Today's date in UTC (the app uses the phone's local date)
fn today_utc() -> (i32, u32, u32) {
    let days = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .unwrap()
        .as_secs() as i64
        / 86_400;
    // Howard Hinnant's civil_from_days
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = (doy - (153 * mp + 2) / 5 + 1) as u32;
    let m = if mp < 10 { mp + 3 } else { mp - 9 } as u32;
    let y = (yoe + era * 400 + i64::from(m <= 2)) as i32;
    (y, m, d)
}
