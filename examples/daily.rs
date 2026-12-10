//! Prints a day's answers, for checking: cargo run --example daily 2026 12 10
fn main() {
    let args: Vec<u32> = std::env::args()
        .skip(1)
        .map(|a| a.parse().expect("numbers: YEAR MONTH DAY"))
        .collect();
    let [year, month, day] = args[..] else {
        panic!("usage: daily YEAR MONTH DAY");
    };
    for len in wordr::MIN_LEN..=wordr::MAX_LEN {
        let game = wordr::Game::daily(year as i32, month, day, len)
            .expect("a real date");
        println!("{len}: {}", game.answer());
    }
}
