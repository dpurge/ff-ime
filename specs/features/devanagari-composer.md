---
title: Devanagari composer for Hindi
kind: feature
status: done
version: 1
updated: 2026-12-16
---

## Problem / Motivation

Typing Hindi in Devanagari needs context: a vowel key is a vowel sign after a consonant but an independent vowel elsewhere, and consonants in a cluster need a virama between them. A flat Quail table cannot do this. The roadmap item `devanagari-composer` asked for a composer that does it, with the key scheme the user already uses in their Hindi Quail table.

## Acceptance Criteria

- Method id `hin-deva` (confirmed by the user), registered in `methods/ffime-method-hin-deva.el`, engine in `engines/ffime-engine-devanagari.el`.
- The key scheme is exactly the user's existing Hindi Quail table: consonant keys, vowel keys, the signs `z` `M` `H` `Z`, the backquote as virama, backquote plus a vowel key as a forced independent vowel, digits to Devanagari digits, and `.` `..` `...` to the danda forms.
- A vowel key after an open consonant is a vowel sign; anywhere else it is an independent vowel.
- A consonant after a bare consonant inserts a virama (`kR` gives क्ष, the example from the design brief). The key `a` closes a consonant without a sign.
- Marks (nukta, vowel sign, candrabindu, anusvara, visarga) are emitted in Unicode order regardless of typing order. No virama is inserted after a mark.
- Backspace removes one raw key. The whole word stays in the preedit until a key that is not part of the scheme is typed.

## Approach

Memory consulted: none — no memory.md exists yet

The composer keeps the raw keys and derives the text from them in two pure steps: a tokenizer (longest match, keys of up to 3 characters) and a fold of the tokens into aksharas (syllable units). Because the text is always derived from the raw keys, backspace needs no undo logic. There is no table of conjuncts; the virama rule produces them and the font draws the glyphs.

## Affected Areas

- `methods/ffime-method-hin-deva.el`
- `engines/ffime-engine-devanagari.el`
- `tests/ffime-devanagari-test.el`
- `phraseforge-ime.el` (requires `ffime-method-hin-deva`)

## Out of Scope

- Conjunct glyph tables.
- Other Indic scripts.
- Hindi dictionary conversion.
- A Latin or IAST typing scheme (the user's existing `inc-latn` Quail method covers IAST).

## Implementation Notes

- The tokenizer is `ffime-devanagari--tokens-of`, the fold is `ffime-devanagari--aksharas`, and `ffime-devanagari-render` joins them.
- The Quail copy of the user's Hindi table is `hin-deva-quail` (spec `quail-methods`); it is separate from this composer.
- `tests/ffime-devanagari-test.el` has 9 tests, including backspace and an end-to-end test of the method.
- The user tried `hin-deva` by hand and it works.
- Unverified: rendering of combining marks in the user's font (the user only said it works), and the longest-match tokenizer for rarely used sequences.

The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)` (the count was 74 at this slice).
- `task compile-check`: no warnings printed; the `.elc` files were removed.
- By hand: the user tried `hin-deva` and it works. Coverage gap: rarely used key sequences.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

The roadmap slug `devanagari-composer` was removed from `specs/roadmap.md` because the item is implemented.
