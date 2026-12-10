# Word lists

`answers-N.txt` are the words a game can ask for, and `allowed-N.txt`
the words that may be guessed, for N = 4 to 7 letters. One lowercase
word per line, sorted. The library builds them in (`src/words.rs`).

**Changing these files changes the daily words** (which word falls on
which day), so do it on purpose and update `test_daily_words_fixed` in
`src/lib.rs`.

## Where they come from

They are made by `tools/make-words.py` from:

- The English Speller Database (ESDB, formerly SCOWL) by Kevin
  Atkinson, https://wordlist.aspell.net, as plain lists from
  https://app.aspell.net/create with US spelling, variant level 0, and
  diacritics stripped: size 35 ("small") for the answers and size 80
  for the allowed guesses. Downloaded 2026-12-10 (ESDB revision 92f7c7b).
  Its copyright notice, which must go with any copy of these lists, is
  in `SCOWL-COPYRIGHT`.
- The "List of Dirty, Naughty, Obscene, and Otherwise Bad Words" (`en`)
  by Shutterstock, https://github.com/LDNOOBW/List-of-Dirty-Naughty-Obscene-and-Otherwise-Bad-Words,
  CC BY 4.0. Only used to leave words out of the answers; it is not
  copied here.

To rebuild them, download the three lists (for example with the URLs
below) into a folder of their own, then run from the repository root:

```
curl -o us-35.txt 'https://app.aspell.net/create?max_size=35&spelling=US&max_variant=0&diacritic=strip&download=wordlist&encoding=utf-8&format=inline'
curl -o us-80.txt 'https://app.aspell.net/create?max_size=80&spelling=US&max_variant=0&diacritic=strip&download=wordlist&encoding=utf-8&format=inline'
curl -o bad-en.txt 'https://raw.githubusercontent.com/LDNOOBW/List-of-Dirty-Naughty-Obscene-and-Otherwise-Bad-Words/master/en'
python3 -I tools/make-words.py us-35.txt us-80.txt bad-en.txt
```

Sizes above 80 would bring in another copyright notice (UKACD); see
https://wordlist.aspell.net.

## What the script keeps

- Only words of the letters a-z: no proper nouns, abbreviations, or
  contractions.
- Answers leave out offensive words and inflections of other common
  words (plurals, -ed, -ing, and -er/-est where unambiguous: "tried",
  "bulls", "saner"), so answers are mostly base forms. "tower" and
  "water" stay.
- Allowed guesses are every size-80 word plus the answers, so real words
  are not refused.
