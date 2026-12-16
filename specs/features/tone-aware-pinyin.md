---
title: Tone-aware pinyin input
kind: feature
status: done
version: 1
updated: 2026-12-16
---

## Problem / Motivation

The Shuangpin methods `cmn-hans` and `cmn-hant` type syllables without tones, so one code such as `ni` offers every character with that sound. The `transcription` column of the dictionaries already holds the tones (pinyin with tone marks). The user wants to type the tone as an option, to see it in the preedit and to narrow the candidates by it, without changing the two existing methods.

## Acceptance Criteria

- Two new methods exist: `cmn-hans-tone` (in `methods/ffime-method-cmn-hans.el`, dictionary `cmn-hans.tsv`) and `cmn-hant-tone` (in `methods/ffime-method-cmn-hant.el`, dictionary `cmn-hant.tsv`). `cmn-hans` and `cmn-hant` are unchanged.
- A tone is a digit 1-5 typed after the two keys of a syllable; 5 is the neutral tone. A digit that does not follow a complete syllable, a digit at the start, or a second digit for one syllable is rejected (`ni3hk`, `ni3hk3` are valid; `3`, `n3`, `ni33` are not).
- The preedit shows tone marks: `ni3hk3` shows `nǐ hǎo`; a syllable typed without a digit is shown without a mark (`ni3hk` shows `nǐ hao`); the umlaut is shown as `ü`. Tone 5 shows no mark.
- Typed tones filter the candidates: `ni3` offers only entries whose tone for that syllable is 3, `ni2` only tone 2. A syllable without a digit matches any tone. When no candidate matches the typed tones, all candidates are shown instead (the user is never stuck: `ni1` shows the unfiltered list).
- The tones of a dictionary entry are read from its `transcription` column, aligned with its code. An entry whose transcription is empty or cannot be aligned with its code is never filtered out.
- Because digits are taken by tones, a candidate is picked with Shift+1 .. Shift+5 (the keys `!@#$%`) or SPC; `=` and `-` still page.
- `tests/ffime-tones-test.el` passes offline.

## Approach

Memory consulted: none — no memory.md exists yet

Three small, separate parts in `engines/ffime-engine-tones.el`, each usable alone:

- `ffime-tones-parse` wraps `ffime-shuangpin-parse`: it takes the tone digits out of the key string, parses the letters, and puts `(:tone N)` into the `features` of the tokens of the syllable.
- `ffime-tones-render` and `ffime-tones-mark` turn a token into its syllable with the tone mark; the mark goes on `a` or `e` if present, on the `o` of `ou`, otherwise on the last of `i o u v`.
- `ffime-tone-converter` wraps another converter and keeps the candidates whose tones match; `ffime-tones-of-entry` reads the tones of an entry from its `transcription`.

The conversion composer got a new slot `render-token` (default `ffime-token-text`) that turns a token into the text shown in the preedit; the tone methods set it to `ffime-tones-render`. `methods/ffime-method-cmn.el` builds both kinds of method: `ffime-cmn-register` takes an optional `tones` argument, and with it the composer uses the tone parser, the tone converter, `select-keys` `!@#$%` and `key-chars` that include `12345`.

Decisions of the user (2026-12-16): separate methods instead of a mode of the existing ones; digits 1-5 after the syllable with 5 neutral; tone marks in the preedit; typed tones filter and fall back to the unfiltered list; a syllable without a digit matches any tone; Shift+1..5 or SPC pick; the entry tones come from the `transcription` column.

## Affected Areas

- `engines/ffime-engine-tones.el` (new)
- `engines/ffime-engine-conversion.el` (slot `render-token`)
- `methods/ffime-method-cmn.el` (`tones` argument)
- `methods/ffime-method-cmn-hans.el`, `methods/ffime-method-cmn-hant.el` (the two new methods)
- `tests/ffime-tones-test.el`

## Out of Scope

- The modes `strict` and `partial` of the original idea (strict: a missing tone is an error; partial: tones for only some syllables) were not built; the only behaviour is the one described above.
- Changing `cmn-hans` and `cmn-hant`.
- Tone sandhi and tone changes.
- Filling or checking the `transcription` values of the dictionaries.
- Tone input for Wubi.

## Implementation Notes

- Implemented as described in Approach; files are listed under Affected Areas.
- `tests/ffime-tones-test.el` has eight tests: `ffime-tones-mark-placement`, `ffime-tones-of-entry-reads-the-transcription`, `ffime-tones-parse-attaches-tones`, `ffime-tones-preedit-shows-marks`, `ffime-tones-filter-candidates`, `ffime-tones-no-match-falls-back-to-all`, `ffime-tones-neutral-and-selection`, `ffime-cmn-hans-tone-end-to-end` (it also runs `cmn-hant-tone`). They use the frozen fixture `tests/fixtures/cmn-fixture.tsv`, not the sample dictionaries.
- The filter compares only as many syllables as were typed: a completion with more syllables than typed is kept when the typed tones agree (`ni3` keeps `你好` and `你好吗`, as `ffime-tones-filter-candidates` checks).
- The tone methods also use the punctuation table (spec `chinese-punctuation`).
- Unverified: the user has not tried `cmn-hans-tone` or `cmn-hant-tone` by hand (try: `task try`, `C-\` then `cmn-hans-tone`, type `ni3hk3` and see `nǐ hǎo`, then SPC gives 你好); the Shift+1..5 keys are written for a keyboard where Shift+1..5 produce `!@#$%`, which is not checked on other layouts; the tone values in the sample dictionaries were written by the assistant and not checked by a native speaker; the modes `strict` and `partial` from the original idea were not built.

The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)`. The count includes the eight tone tests.
- `task compile-check`: not re-run for this record.
- Coverage gap: no hand test (see Implementation Notes).
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

No documentation other than this spec was changed for this feature.
