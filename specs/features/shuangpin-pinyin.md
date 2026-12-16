---
title: Shuangpin pinyin input and dictionary trie
kind: feature
status: done
version: 4
updated: 2026-12-16
---

## Problem / Motivation

Chinese input needs Microsoft Shuangpin keys turned into pinyin syllables, and the syllables turned into dictionary candidates. The dictionary must be independent of the keyboard scheme, so that other schemes and languages can reuse it.

## Acceptance Criteria

- `ffime-trie.el`: a prefix tree over unit lists with insert, lookup, prefix and common-prefixes.
- `ffime-dictionary.el`: `ffime-entry` (slots `phrase` and `transcription`, among others), a hash index plus the trie, and a UTF-8 TSV loader whose errors name `file:line`. The TSV columns are `code, phrase, transcription, frequency, annotation`. A separator of `""` means one unit per character.
- `ffime-candidates.el`: `ffime-candidate` (slots `phrase` and `transcription`, among others; accessors such as `ffime-candidate-phrase`), ranking, deduplication and paging.
- `ffime-converter.el`: `ffime-token` (its `text` slot holds a syllable, not dictionary content), the generic `ffime-convert`, and a dictionary converter that returns exact matches before completions.
- `engines/ffime-engine-pinyin.el`: a scheme is an initials table, a finals table and a legal-syllable set. The parser tries every final a key can mean and keeps the legal syllables. Umlaut spelling rules apply. The key `o` is the zero-initial key.
- `engines/ffime-engine-conversion.el`: a generic composer made of parser, converter and candidate paging. Digits 1-9 select a candidate, SPC selects the first, `=` and `-` page, DEL edits, RET commits the typed letters.
- `methods/ffime-method-cmn.el`: the shared Shuangpin registration, function `ffime-cmn-register` (id, description, dictionary file).
- `methods/ffime-method-cmn-hans.el` and `methods/ffime-method-cmn-hant.el`: the methods `cmn-hans` and `cmn-hant` (ids follow `<ISO 639-3>-<ISO 15924>`); each gives an id and a dictionary file. The same files also register `cmn-hans-tone` and `cmn-hant-tone` (spec `tone-aware-pinyin`).
- The Mandarin methods read `dictionaries/cmn-punctuation.tsv`; a punctuation key is inserted at once or offers candidates, and `;` after a finished syllable is punctuation (spec `chinese-punctuation`).
- `dictionaries/pinyin-syllables.txt`: 405 legal toneless syllables, generated once from the key list of a third-party character map, u-umlaut written `v`.
- `dictionaries/cmn-hans.tsv`: 27 sample entries in Simplified characters, with the `transcription` column in pinyin with tone marks on the main vowel, neutral tone unmarked, syllables of one word written together (for example `nǐhǎo`, `wǒmen`, `xièxie`), extended by hand and reloaded on each activation.
- `dictionaries/cmn-hant.tsv`: the same 27 sample entries converted to Traditional characters, with the same tone-mark `transcription` values. The two dictionary files are independent.
- A new generic `ffime-compose-status` supplies the candidate line. `ffime-display-status` in `ffime-display.el` shows it in the echo area (no *Messages* logging) and clears it at the end of a session; the overlay shows only the preedit, so the candidate list is not drawn after point.

## Approach

Memory consulted: none — no memory.md exists yet

This spec also covers the roadmap item `dictionary-trie`, because the trie and the dictionary loader are the base of the Shuangpin conversion and were built in the same slice.

The parser, the converter and the candidate list are three independent parts. `ffime-conversion-composer` glues them behind the existing composer interface. The Shuangpin scheme is data (tables), so another scheme only needs new tables. The dictionary is indexed by units, not by keys, so it does not depend on the scheme.

## Affected Areas

- `ffime-trie.el`
- `ffime-dictionary.el`
- `ffime-candidates.el`
- `ffime-converter.el`
- `ffime-composer.el` (generic `ffime-compose-status`)
- `ffime-input.el` (calls the preedit and status display functions)
- `ffime-display.el` (`ffime-display-status`)
- `engines/ffime-engine-pinyin.el`
- `engines/ffime-engine-conversion.el`
- `methods/ffime-method-cmn.el`
- `methods/ffime-method-cmn-hans.el`
- `methods/ffime-method-cmn-hant.el`
- `dictionaries/cmn-punctuation.tsv` (see `chinese-punctuation`)
- `dictionaries/pinyin-syllables.txt`
- `dictionaries/cmn-hans.tsv`
- `dictionaries/cmn-hant.tsv`
- `tests/ffime-dictionary-test.el`
- `tests/ffime-pinyin-test.el`
- `tests/run-all.el`
- `Taskfile.yml`

## Out of Scope

- Tone-aware filtering in `cmn-hans` and `cmn-hant` (the `transcription` column is used for filtering only by the separate methods `cmn-hans-tone` and `cmn-hant-tone`; spec `tone-aware-pinyin`).
- Abbreviation and fuzzy matching.
- Partial selection of part of the input (a selection always commits the whole input).
- User frequency learning: built later for all conversion-composer methods, see `specs/features/user-learning.md`.
- Hanja.
- Wubi.

## Implementation Notes

Files written: the source, dictionary and method files listed under Acceptance Criteria, plus `tests/ffime-dictionary-test.el`, `tests/ffime-pinyin-test.el` and `tests/run-all.el`. The Taskfile task `task test` runs every `tests/*-test.el` through `tests/run-all.el`.

Rename requested by the user: the dictionary columns and struct slots now use the PhraseForge vocabulary. TSV columns `text, reading` became `phrase, transcription`; `ffime-entry` and `ffime-candidate` slots `text, reading` became `phrase, transcription` (accessors `ffime-entry-phrase`, `ffime-candidate-phrase` and so on). `ffime-token` keeps `text`. The `transcription` values in `dictionaries/cmn-hans.tsv` and `dictionaries/cmn-hant.tsv` were converted from tone digits (`ni3 hao3`) to tone marks (`nǐhǎo`) by a script and spot-checked by the assistant only.

The user tried the Simplified method (`cmn-hans`) by hand and it works. The user complained that the candidate list was drawn after point; that triggered a change: the list now goes to the echo area through `ffime-display-status`. The user has NOT yet re-tried this. Method ids are now `cmn-hans` and `cmn-hant` (shared code in `methods/ffime-method-cmn.el`); the Simplified dictionary is `dictionaries/cmn-hans.tsv`. New tests in `tests/ffime-pinyin-test.el`: `ffime-cmn-hans-end-to-end`, `ffime-candidates-stay-out-of-the-text-line`, `ffime-cmn-hant-uses-its-own-dictionary`.

Later change for the feature `japanese-kana-conversion`: the generic conversion composer in `engines/ffime-engine-conversion.el` gained two slots, `separator` (the string between units in the preedit; `" "` by default, `""` for kana) and `finish-function` (what RET commits; `nil` keeps the typed letters used here). Pinyin behavior is unchanged.

Later changes (2026-12-16): Chinese punctuation (spec `chinese-punctuation`; the composer gained the slots `punctuation` and `punctuation-key`) and the tone methods `cmn-hans-tone` and `cmn-hant-tone` (spec `tone-aware-pinyin`; the composer gained the slot `render-token`). The behaviour of `cmn-hans` and `cmn-hant` for letters is unchanged; only punctuation keys now produce Chinese punctuation.

Bug found and fixed during the slice: the composer crashed when a selection was made with no candidate list.

Later change (2026-12-16): the user replaced `dictionaries/cmn-hans.tsv` with a full single-character dictionary and found that only five candidates were shown; the keys 6-9 did nothing and 0 committed the first candidate with a literal 0. `cmn-hans` and `cmn-hant` (the non-tone methods) now show ten candidates per page: `page-size` 10 and `select-keys` "1234567890", so 1-9 pick the first nine of the page and 0 picks the tenth (the positional mapping of `select-keys` already makes the last key pick the page-size'th candidate; no engine change was needed). The page indicator now names the paging keys: "(2/17; =/- page)". The tone methods and Wubi are unchanged (the tone digits are taken; Wubi can adopt the same two slots if wanted). New tests: `ffime-mandarin-methods-offer-ten-candidates`, `ffime-conversion-picks-the-ten-with-keys-0-9`.

Unverified:

- `cmn-hant` has NOT been tried by hand.
- The echo-area candidate display has NOT been tried by hand (the offline tests cover it). Try: `task try`, then `C-\` and choose `cmn-hans` (or `cmn-hant`), type `nihk` then SPC; expected result 你好 in both methods.
- The Shuangpin scheme tables were taken from the installed third-party package's scheme definition and are checked only through the tests, not against Microsoft's published chart.
- The transcription and frequency values in `dictionaries/cmn-hans.tsv` (and the Traditional conversion in `dictionaries/cmn-hant.tsv`) were written by the assistant and are not verified by a native speaker.

The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)`. At the time of the Shuangpin slice the count was 46.
- `task compile-check`: no warnings (output contained no "warning" line).
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

No documentation other than this spec was changed for this feature.
