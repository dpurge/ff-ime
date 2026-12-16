---
title: Hangul typed in romanization
kind: feature
status: done
version: 1
updated: 2026-12-16
---

## Problem / Motivation

The user wants to type Korean without memorizing a keyboard layout. The existing Dubeolsik method needs the layout to be learned; a method that takes Revised Romanization letters does not.

## Acceptance Criteria

- A new method `kor-kore` types Korean in Revised Romanization letters.
- The Dubeolsik keyboard-layout method is renamed `kor-kore-kbd`; its behaviour is unchanged. Both methods stay.
- The letters of the RR table are read letter by letter, and position decides the role: a consonant before a vowel is an initial, a consonant anywhere else is a final.
- As a final, g/k, d/t and b/p give ㄱ ㄷ ㅂ; r and l both give ㄹ in every position.
- ng, kh, th and ph are final-only (ㅇ ㅋ ㅌ ㅍ).
- A silent ㅇ is added automatically at the start of a word and after another vowel.
- After a final consonant a hyphen marks the syllable boundary: `hanguk-eo` gives 한국어, while `hangugeo` gives 한구거. A hyphen that is not before a vowel is an ordinary hyphen.
- The user types the letters of the spelling, not of the pronunciation: `habnida` gives 합니다 and `hamnida` gives 함니다.
- The whole word stays in the preedit until a key that is not part of the scheme arrives; backspace removes one key.

## Approach

Memory consulted: none — no memory.md exists yet

Input is typed in two pure steps. `ffime-hangul-rr-jamos` turns the raw keys into jamo; then the Hangul syllable builder joins them. The keyboard composer's jamo-feeding step was extracted into `ffime-hangul--feed` in `engines/ffime-engine-hangul.el` and is shared by both front ends; there is no syllable table.

Spelling-based input was chosen because RR as used in PhraseForge lessons is pronunciation-based and not reversible. A pronunciation-based mode with a word dictionary was offered and not chosen.

## Affected Areas

- `methods/ffime-method-kor-kore.el` (new method `kor-kore`)
- `methods/ffime-method-kor-kore-kbd.el` (renamed Dubeolsik method `kor-kore-kbd`)
- `engines/ffime-engine-hangul-rr.el`
- `engines/ffime-engine-hangul.el` (`ffime-hangul--feed` extracted)
- `phraseforge-ime.el` (requires both methods)
- `tests/ffime-hangul-rr-test.el`

## Out of Scope

- Pronunciation-based input.
- Hanja conversion.
- Case-insensitive letters: uppercase letters end the word.
- A Korean dictionary.

## Implementation Notes

Implemented as described in Approach. Files: `engines/ffime-engine-hangul-rr.el` (`ffime-hangul-rr-jamos`, `ffime-hangul-rr-render`, composer `ffime-hangul-rr-composer`), `methods/ffime-method-kor-kore.el`, `methods/ffime-method-kor-kore-kbd.el`, `tests/ffime-hangul-rr-test.el`.

Not yet tried by hand: `task try`, then `C-\` and `kor-kore`, type `hanguk-eo` and SPC; the expected result is 한국어.

Unverified: behaviour on rarely used final-consonant clusters beyond those in the tests.

The constitution file `specs/tech-stack.md` still lists `kor-kore` as a method id; it stays correct for the new romanization method, but it does not mention `kor-kore-kbd`. Proposed, not applied: add `kor-kore-kbd` to that list.

The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)` (the run covers all `tests/*-test.el`). It was 83 tests at the time of this slice.
- `task compile-check`: no warning lines in the output.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

No documentation other than this spec was changed for this feature.
