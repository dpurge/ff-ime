---
title: Japanese romaji to kana to kanji
kind: feature
status: done
version: 1
updated: 2026-12-16
---

## Problem / Motivation

Typing Japanese needs two steps: romaji keys become kana, and the kana become kanji candidates from a dictionary. The roadmap item `japanese-kana-conversion` asked for this on top of the generic conversion composer and the dictionary and trie built for Chinese input.

## Acceptance Criteria

- Method id `jpn-jpan` (language `jpn`, script code `jpan`, ISO 15924 Jpan), registered in `methods/ffime-method-jpn-jpan.el`, engine in `engines/ffime-engine-kana.el`.
- Rename note: the method id, the dictionary and the method file were called `jpn-japn` until 2026-12-16. The script code was wrong; Japanese is Jpan in ISO 15924, so everything is now `jpn-jpan`.
- `ffime-kana-romaji` and `ffime-kana-parse` turn romaji into hiragana. The romaji table is built from consonant rows, yoon prefixes and a short list of exceptions, not written out in full. It handles Hepburn and kunrei spellings, yoon, double consonants (`kka` gives っか, `tchi` gives っち), the `n` rules (a lone trailing `n` and `n` before a consonant give ん, `nn` and `n'` give ん, `nna` gives ん followed by な), `-` as ー, `,` as 、, `.` as 。, and small kana via `x` or `l`. Incomplete romaji stays pending; unknown letters stay literal.
- `ffime-kana-converter` returns, in this order: exact dictionary matches, the best chain of words when the input is several words (added by `specs/features/japanese-segmentation.md`), the typed hiragana, its katakana, then dictionary entries that only start with the input. Exact and prefix lookup is on the whole input.
- Keys: SPC picks the first candidate, digits 1-9 pick, `=` and `-` page, DEL edits the romaji, RET commits the hiragana (plus any pending romaji).
- `dictionaries/jpn-jpan.tsv` holds 46 sample entries (28 words, 11 grammar rows added by `specs/features/japanese-segmentation.md`, and the verb する plus six adjective rows (大きい, 小さい, 新しい, 高い, いい, 良い) added by `specs/features/japanese-conjugation.md`; verbs and adjectives carry `pos=` classes whose forms are generated when the dictionary loads). The code column is hiragana, one unit per character (dictionary separator `""`); the transcription column is Hepburn with macrons.
- `tests/fixtures/jpn-fixture.tsv` is a frozen copy of the dictionary for the tests.

## Approach

Memory consulted: none — no memory.md exists yet

Two independent parts are glued together by the generic conversion composer: a romaji parser (keys to hiragana tokens plus the pending romaji) and a converter (hiragana to candidates). The romaji table is generated from data rows, which keeps it short and checkable.

The generic conversion composer (`engines/ffime-engine-conversion.el`) gained two slots for this feature:

- `separator`: the string placed between units in the preedit; `" "` by default, `""` for kana.
- `finish-function`: a function from composer to the text that RET commits; `nil` keeps the old behavior (the typed keys). Kana uses `ffime-kana-committed-text`, which commits the hiragana plus pending romaji instead of the typed letters.

## Affected Areas

- `methods/ffime-method-jpn-jpan.el`
- `engines/ffime-engine-kana.el`
- `engines/ffime-engine-conversion.el` (slots `separator`, `finish-function`)
- `dictionaries/jpn-jpan.tsv`
- `tests/ffime-kana-test.el`
- `tests/fixtures/jpn-fixture.tsv`
- `specs/features/shuangpin-pinyin.md` (Implementation Notes mention the composer change)

## Out of Scope

- Sentence segmentation: built in `specs/features/japanese-segmentation.md`. Conjugation is built in `specs/features/japanese-conjugation.md`; the rest of the roadmap item `japanese-morphology` is not built.
- Viterbi search and connection costs.
- Katakana and half-width input modes (built in `specs/features/japanese-kana-modes.md`).
- User learning of candidate order: built later, see `specs/features/user-learning.md`.
- Okurigana handling beyond what the dictionary entries contain.

## Implementation Notes

- Files: `methods/ffime-method-jpn-jpan.el`, `engines/ffime-engine-kana.el`, `dictionaries/jpn-jpan.tsv`, `tests/ffime-kana-test.el`, `tests/fixtures/jpn-fixture.tsv`; slot additions in `engines/ffime-engine-conversion.el`.
- `tests/ffime-kana-test.el` has 15 tests, including the end-to-end test `ffime-jpn-jpan-method-end-to-end` and tests for RET committing kana instead of romaji and for DEL editing romaji.
- The dictionary file has 46 data lines (28 plus 11 grammar rows plus する plus six adjective rows; checked by counting lines that are neither comments nor blank); the fixture file has the same 46 data lines but is no longer byte-identical: the dictionary has six extra comment lines (five documenting the `pos=` classes, one before the grammar rows; checked with `diff`).
- Unverified: the user has not tried `jpn-jpan` by hand. Command: `task try`, then `C-\` `jpn-jpan`, type `nihongo` then SPC and expect 日本語; type `kanji` then `2` and expect 感じ.
- Unverified: the sample readings, frequencies and phrases are the assistant's and have not been checked by a native speaker; the Hepburn transcriptions are unchecked as well.

The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)`. The count was 74 at this slice and includes the 15 kana tests.
- `task compile-check`: ran `batch-byte-compile` over `ffime-*.el engines/*.el methods/*.el phraseforge-ime.el`, printed no warnings, and removed the `.elc` files.
- Coverage gap: the by-hand check above has not been done.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

The roadmap slug `japanese-kana-conversion` was removed from `specs/roadmap.md` because the item is implemented.
