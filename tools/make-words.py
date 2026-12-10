#!/usr/bin/env python3
"""
Builds wordr's word lists, words/answers-N.txt and words/allowed-N.txt for
N = 4..7, from downloaded source lists. See words/README.md for where to
get them. Run from the repository root:

    python3 -I tools/make-words.py SMALL.txt LARGE.txt BAD.txt

SMALL.txt  ESDB (SCOWL) word list, size 35, US spelling: the answers
LARGE.txt  ESDB (SCOWL) word list, size 80, US spelling: allowed guesses
BAD.txt    LDNOOBW "en" list: words never used as answers

Answers are the common words that are not offensive and not an
inflection (plural, -ed, -ing, -er, -est) of another common word.
Allowed guesses are every word in the large list, plus the answers.
Only words of the letters a-z are used, so proper nouns, abbreviations,
and contractions are left out.
"""

import re
import sys
from pathlib import Path

LENGTHS = range(4, 8)
WORD = re.compile(r"[a-z]+")


def read_esdb(path):
    """The words of an ESDB list: its header ends at a line of '---'."""
    text = Path(path).read_text(encoding="utf-8")
    header, sep, body = text.partition("\n---\n")
    if not sep:
        sys.exit(f"{path}: no '---' line ending the header")
    return {w for w in body.split() if WORD.fullmatch(w)}


def read_bad(path):
    """Single words of the offensive list (it also holds phrases)."""
    lines = Path(path).read_text(encoding="utf-8").splitlines()
    return {w.strip() for w in lines if WORD.fullmatch(w.strip())}


def stems(word):
    """Base forms that `word` could be an inflection of."""
    out = set()

    def add(stem):
        if len(stem) >= 2:
            out.add(stem)

    def undouble(stem):
        # stopped -> stop, bigger -> big
        if len(stem) >= 3 and stem[-1] == stem[-2]:
            add(stem[:-1])

    # Plurals and third person: bulls, dishes, berries (not "glass")
    if word.endswith("ies"):
        add(word[:-3] + "y")
    if word.endswith("es"):
        add(word[:-2])
    if word.endswith("s") and not word.endswith("ss"):
        add(word[:-1])
    # Past tense: tried, foamed, dared, stopped
    if word.endswith("ied"):
        add(word[:-3] + "y")
    if word.endswith("ed"):
        add(word[:-2])
        add(word[:-1])
        undouble(word[:-2])
    # -ing: foaming, making, stopping
    if word.endswith("ing"):
        add(word[:-3])
        add(word[:-3] + "e")
        undouble(word[:-3])
    # Comparatives only where the form is unambiguous: saner, bigger,
    # tidier (not tower -> tow, or water -> wat)
    for suffix in ("er", "est"):
        if word.endswith(suffix):
            base = word[: -len(suffix)]
            add(base + "e")
            undouble(base)
            if base.endswith("i"):
                add(base[:-1] + "y")
    return out


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    small, large, bad = sys.argv[1:]
    common = read_esdb(small)
    every = read_esdb(large)
    offensive = read_bad(bad)

    def is_answer(word):
        if word in offensive or stems(word) & offensive:
            return False
        return not stems(word) & common

    out = Path("words")
    out.mkdir(exist_ok=True)
    for n in LENGTHS:
        answers = sorted(w for w in common if len(w) == n and is_answer(w))
        allowed = sorted({w for w in every | common if len(w) == n})
        (out / f"answers-{n}.txt").write_text("\n".join(answers) + "\n")
        (out / f"allowed-{n}.txt").write_text("\n".join(allowed) + "\n")
        print(f"{n} letters: {len(answers)} answers, {len(allowed)} allowed")


if __name__ == "__main__":
    main()
