---
title: Chinese punctuation for the Mandarin methods
kind: feature
status: done
version: 1
updated: 2026-12-16
---

## Problem / Motivation

Typing Chinese text needs full-width punctuation (，。？！「」 and so on) without switching the input method. The Wubi table of the user's Quail copy had 18 punctuation rules, some with several choices per key; they were left out of the Wubi dictionary (spec `wubi-zixing`) and the Shuangpin methods had no punctuation at all. This feature gives all `cmn-*` methods the same punctuation behaviour, driven by one data file.

## Acceptance Criteria

- `dictionaries/cmn-punctuation.tsv` holds the punctuation: 18 keys, 32 lines (the columns are `code, phrase, transcription, frequency`; the transcription is empty; the rank of a line inside its key is its frequency, 1000, 999, ...). Its header keeps the original authors' GPL notice.
- `ffime-conversion-composer` (`engines/ffime-engine-conversion.el`) has two slots: `punctuation` (a dictionary, key to text) and `punctuation-key` (the key that waits for its candidate to be picked).
- A key with one entry in the table is inserted at once, for example `,` gives `，` and `?!` gives `？！`. What was typed before is committed first (`nihk,` gives `你好，`; Wubi `afcn,` gives `靶，`).
- A key with several entries shows them as candidates (for example `.` shows `1.。 2..`) and waits for the next key:
  - a digit 1-9 (the composer's `select-keys`) picks that candidate, SPC picks the first;
  - `=` and `-` turn the page;
  - any other key takes the first candidate and is then handled as a new key (`.,` gives `。，`; `..` gives `。` and the second `.` waits).
- While a key waits, the preedit is that key, backspace cancels it (nothing is inserted) and RET commits the first candidate.
- In the Shuangpin methods, `;` after a finished syllable is punctuation (`ni;` gives `你；`), because it cannot continue the syllable; as the second key of a syllable it stays the key of `ing`. A key that continues nothing and has no punctuation entry is ignored.
- With no punctuation table (`punctuation` is nil) the key is inserted as typed.
- `cmn-hans`, `cmn-hant` and `cmn-hans-wubi` read `cmn-punctuation.tsv` (`methods/ffime-method-cmn.el` and `methods/ffime-method-cmn-hans-wubi.el` through `ffime-wubi-make-composer` in `engines/ffime-engine-wubi.el`).
- `tests/ffime-punctuation-test.el` passes offline, with the fixture `tests/fixtures/cmn-punctuation-fixture.tsv`.

## Approach

Memory consulted: none — no memory.md exists yet

The punctuation lookup is part of the generic conversion composer, so every method that sets the `punctuation` slot gets it. The table is a normal dictionary loaded with separator `""` and the cached loader `ffime-dictionary-load-tsv-cached`; the candidates of a key come from `ffime-candidates-from-entries` and are paged by the same candidate list as normal candidates. A waiting key is the state `punctuation-key`; while it is set, `ffime-compose-key` hands every key to `ffime-conversion--punctuation-step` first.

The 18 keys are `- , ; : ! ? . ' " ( ) [ ] * / \ < >`. The mapping and the order of the choices come from the user's original Wubi table. The data file is read again when it changes: edit the TSV and switch the method off and on.

## Affected Areas

- `engines/ffime-engine-conversion.el` (slots `punctuation`, `punctuation-key`; functions `ffime-conversion--other-key`, `ffime-conversion--punctuation-step`; backspace, preedit, finish and reset handle a waiting key)
- `engines/ffime-engine-wubi.el` (optional `punctuation-file` argument)
- `methods/ffime-method-cmn.el`, `methods/ffime-method-cmn-hans-wubi.el`
- `dictionaries/cmn-punctuation.tsv`
- `tests/ffime-punctuation-test.el`, `tests/fixtures/cmn-punctuation-fixture.tsv`

## Out of Scope

- Pairing of quotation marks (the first and second `"` are two separate choices, not an open and close pair).
- Punctuation for the Japanese and other methods: `methods/ffime-method-jpn-jpan.el` does not set the `punctuation` slot.

## Implementation Notes

- Implemented as described in Approach; files are listed under Affected Areas.
- `tests/ffime-punctuation-test.el` has eight tests: `ffime-punct-single-entry-shuangpin`, `ffime-punct-single-entry-wubi`, `ffime-punct-without-table-is-literal`, `ffime-punct-several-entries-wait-for-a-pick`, `ffime-punct-any-other-key-takes-the-first-and-goes-on`, `ffime-punct-after-letters-commits-them-first`, `ffime-punct-backspace-finish-and-paging`, `ffime-punct-methods-use-the-real-table`. They run against a fixture that is a copy of the real table (32 lines), so editing `dictionaries/cmn-punctuation.tsv` does not break them, except the last test, which checks `,` in the real table.
- The two Wubi composers and the Shuangpin composer share the same code path; the tests run the multi-entry cases on both.
- The tone methods `cmn-hans-tone` and `cmn-hant-tone` (spec `tone-aware-pinyin`) also set the `punctuation` slot. Their `select-keys` are `!@#$%`, so there a waiting punctuation key is picked with Shift+1..5 (or SPC), as read from `ffime-cmn--make-composer`; this is not covered by a test.
- Unverified: whether the user has tried the punctuation by hand (not recorded in this task); the tone-method punctuation picks; that the 18 keys and their order match the original Wubi table exactly (the file was converted by a script and the count of 18 keys and 32 lines was re-checked, not each row against the original).

The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)`. The count includes the eight punctuation tests.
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
