---
title: Candidate paging on Tab and Page keys instead of = and -
kind: bugfix
status: done
version: 1
updated: 2026-12-17
branch: main
---

## Problem / Motivation

Candidate paging uses `=` (next page) and `-` (previous page). They are handled as characters in `ffime-compose-key` and `ffime-conversion--punctuation-step` (`engines/ffime-engine-conversion.el`). While candidates are showing, these keys are swallowed, so the user cannot type them. Confirmed bug: in `jpn-jpan`, typing `kaite-` leaves the preedit かいて with no ー, although `-` is in the method's key-chars. The same happens in all conversion methods (`cmn-hans`, `cmn-hant`, `cmn` wubi, `jpn`, signs).

The page indicator in `ffime-candidates.el` (`ffime-candidate-list-format`) prints "(1/3; =/- page)".

Two tests also fail since the 63k-entry `cmn-hans` dictionary was added: `ffime-cmn-hans-end-to-end` (`tests/ffime-pinyin-test.el`, around line 199) and `ffime-learning-method-learns-and-remembers` (`tests/ffime-learning-test.el`, line 67). They run the real dictionary but expect the old sample content.

## Acceptance Criteria

- `ffime-cmn-hans-end-to-end` and `ffime-learning-method-learns-and-remembers` no longer depend on the production dictionary; they use `tests/fixtures/cmn-fixture.tsv`.
- A generic `ffime-compose-page (composer direction)` exists in `ffime-composer.el`; its default returns nil. `ffime-conversion-composer` implements it, including the punctuation candidate popup.
- The commands `ffime-next-page` and `ffime-previous-page` exist in `ffime-input.el`. In `ffime-mode-map` and `ffime-minimal-mode-map`, `<next>` and `TAB` are bound to next, `<prior>` and `<backtab>` to previous.
- When the composer returns nil (no candidates, or only one page), the key is passed through with `ffime--pass-through`.
- `ffime-engine-conversion.el` no longer handles `=` and `-` as paging keys; both are plain characters.
- In Japanese, `-` types ー while candidates are showing.
- The page indicator reads "(1/3; Tab/S-Tab)".
- Tests assert: `-` types ー in Japanese with candidates showing; `=` and `-` are plain characters; paging works through the real key loop (in the style of `ffime-pinyin-test--run-method`); paging keys pass through with one page or no candidates. Existing tests that assert `=/-` (`tests/ffime-pinyin-test.el`, `tests/ffime-dictionary-test.el`, `tests/ffime-punctuation-test.el`) are updated.
- `task test` is all green; `task compile-check` prints no warnings.

## Approach

Memory consulted: none (no memory.md)

The user approved the approach and the defaults. Ordered steps:

1. Make the two failing tests independent of the production dictionary (use `tests/fixtures/cmn-fixture.tsv`); `task test` is green.
2. Add the generic `ffime-compose-page (composer direction)` in `ffime-composer.el` (default returns nil). Implement it for `ffime-conversion-composer`, including the punctuation candidate popup. Add `ffime-next-page` and `ffime-previous-page` in `ffime-input.el`, bound as listed in Acceptance Criteria. When the composer returns nil, the key goes through `ffime--pass-through`.
3. Remove the `=`/`-` handling from `engines/ffime-engine-conversion.el`, change the page indicator to "(1/3; Tab/S-Tab)", update the tests that assert `=/-`, and add the new tests listed in Acceptance Criteria.

## Affected Areas

- `ffime-composer.el`
- `ffime-input.el`
- `ffime-candidates.el`
- `engines/ffime-engine-conversion.el`
- `tests/ffime-pinyin-test.el`
- `tests/ffime-dictionary-test.el`
- `tests/ffime-punctuation-test.el`
- `tests/ffime-learning-test.el`
- `tests/fixtures/cmn-fixture.tsv` (read only)

## Out of Scope

- Windows scripts: `scripts/doctor.ps1` compares the junction target to `(Get-Location).Path` as a plain string. This is unverified, cannot be run on the development machine, and is left unchanged.
- Configurable key variables for paging.
- Other paging styles (arrow keys).

## Implementation Notes

All steps were done on `main`; nothing is committed (the user chose to work on `main` without commits).

1. Tests made independent of the production dictionary: `tests/ffime-pinyin-test.el` registers a test method `cmn-fixture` (fixture `tests/fixtures/cmn-fixture.tsv`, via `ffime-cmn-register`). `ffime-cmn-hans-end-to-end` was renamed `ffime-cmn-method-end-to-end` and, together with `ffime-learning-method-learns-and-remembers` and `ffime-learning-disabled-method-keeps-the-dictionary-order` (`tests/ffime-learning-test.el`), now uses `cmn-fixture`. Baseline before: 146 tests, 2 failed; after step 1: 146/146.
2. `ffime-composer.el`: generic `ffime-compose-page (composer direction)` (default nil). `engines/ffime-engine-conversion.el`: a method for `ffime-conversion-composer` (returns t only with 2+ pages; it also covers the punctuation popup); the `=`/`-` clauses were removed from `ffime-compose-key` and `ffime--punctuation-step`. `ffime-input.el`: `ffime--bind-paging` binds TAB and `<next>` to `ffime-next-page`, `<backtab>` and `<prior>` to `ffime-previous-page` in both `ffime-mode-map` and `ffime-minimal-mode-map`; `ffime--page` passes the key on via `ffime--pass-through` when the composer returns nil (pass-through commits the typed keys, as for any unbound key). `ffime-candidates.el`: the indicator is now "(1/3; Tab/S-Tab)".
3. Tests: new `ffime-pinyin-composer-page-keys-do-nothing-without-a-second-page`, `ffime-pinyin-composer-equals-and-minus-are-plain-characters`, `ffime-page-keys-turn-the-page-in-the-key-loop` (Page Down and Tab through the real loop; helper `ffime-pinyin-test--run-paged` with test method `cmn-fixture-paged`, learning disabled for it) and `ffime-page-key-with-one-page-is-passed-on`. Changed: `ffime-pinyin-composer-pages` and the tests that asserted "=/- page" (`tests/ffime-pinyin-test.el`, `tests/ffime-dictionary-test.el`, `tests/ffime-punctuation-test.el`). Note: a test that picks candidates through the loop must disable learning for its method, or later runs re-rank.

Unverified: the keys were tested through the key loop in batch Emacs only. They were not tried by hand in a GUI or terminal Emacs (S-Tab arrives as `<backtab>` in a GUI; terminals may differ) and not on Windows.

## Validation

- `task test` printed `Ran 150 tests, 150 results as expected, 0 unexpected` (2026-12-17); 0 skipped.
- `task compile-check`: no warnings, no `.elc` left.
- Baseline before the change: 146 tests, 144 passed, 2 failed (pre-existing, caused by the new dictionary).
- Real artifact: the `jpn-jpan` composer typing `kaite-` now gives the preedit かいてー (before the change the `-` was swallowed).
- Call sites (grep): `ffime-compose-page` is used in `ffime-input.el:79` (`ffime--page`) and defined at `ffime-composer.el:31` and `engines/ffime-engine-conversion.el:155`; `ffime-next-page` and `ffime-previous-page` are bound in `ffime-input.el:16-17` via `ffime--bind-paging`, called at `ffime-input.el:21` and `:32`.

## Documentation Review

No README, no `CHANGELOG.md` and no CI, build or release files exist in the repo (checked with `ls -a`). A grep of `specs/` for the old `=`/`-` paging found no other spec that mentions it. Constitution files need no change.
CI review: not applicable (no CI, build or release files in the repo)

## Documentation Updates

None needed (no README or changelog exists); this spec is the record. The roadmap `## Now` section was never used (it is empty), so there is nothing to remove.
