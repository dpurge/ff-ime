---
title: Plain hiragana, katakana and half-width katakana on F6, F7 and F8
kind: feature
status: done
version: 1
updated: 2026-12-17
branch: main
---

## Problem / Motivation

In `jpn-jpan` the user can only get kana as a candidate (hiragana, then katakana in the candidate list) or with RET (hiragana). There is no deliberate way to type plain katakana or half-width katakana. The user asked to choose plain hiragana or katakana.

## Acceptance Criteria

- F6 commits the typed text as hiragana, F7 as katakana, F8 as half-width katakana, and ends the composition.
- It works for the whole word being typed, including ー and small kana: `a-xtu` followed by F7 gives カーッ.
- Composers without kana (for example Mandarin) pass the key on to Emacs unchanged.

## Approach

Memory consulted: none (no memory.md)

- `ffime-composer.el`: generic `ffime-compose-script (composer script)`, default nil; `script` is `hiragana`, `katakana` or `halfwidth`.
- `engines/ffime-engine-conversion.el`: a `script-function` slot in `ffime-conversion-composer` and a method for `ffime-compose-script`. It returns nil while a punctuation candidate waits, and resets the composer after committing.
- `engines/ffime-engine-kana.el`: `ffime-kana-script-text`, which uses `ffime-kana-committed-text`, `ffime-kana-katakana` and `japanese-hankaku` (from Emacs `japan-util`, required there).
- `methods/ffime-method-jpn-jpan.el`: sets `:script-function` to `ffime-kana-script-text`.
- `ffime-input.el`: `ffime--bind-scripts` binds `<f6>`, `<f7>` and `<f8>` to `ffime-commit-hiragana`, `ffime-commit-katakana` and `ffime-commit-halfwidth-katakana` in both `ffime-mode-map` and `ffime-minimal-mode-map`, via `ffime--commit-script`. It passes the key on with `ffime--pass-through` when the composer returns nil.

## Affected Areas

- `ffime-composer.el`
- `ffime-input.el`
- `engines/ffime-engine-conversion.el`
- `engines/ffime-engine-kana.el`
- `methods/ffime-method-jpn-jpan.el`
- `tests/ffime-pinyin-test.el`

## Out of Scope

- A sticky mode that stays on katakana for a whole session (the user chose per-word function keys).
- Converting the preedit in place without committing.
- Windows and GUI hand test.

## Implementation Notes

Done in one step on `main`; nothing is committed.

Tests added in `tests/ffime-pinyin-test.el`: `ffime-function-keys-commit-plain-kana` (nihongo with F6, F7 and F8 gives にほんご, ニホンゴ and ﾆﾎﾝｺﾞ), `ffime-plain-katakana-keeps-the-long-vowel-mark-and-small-kana`, and `ffime-function-key-without-kana-is-passed-on` (helper `ffime-pinyin-test--run-keys`, learning disabled).

Unverified: not tried by hand in an interactive Emacs (command: `task try`, `C-\` `jpn-jpan`, type nihongo, then F7). In a terminal Emacs F6 to F8 may arrive differently. Not tried on Windows.

## Validation

- Before the change: 150 tests. After: `task test` printed `Ran 153 tests, 153 results as expected, 0 unexpected`; 0 skipped.
- `task compile-check`: no warnings.
- Call sites (grep): `ffime-compose-script` is used in `ffime-input.el` (`ffime--commit-script`); `ffime-kana-script-text` is set in `methods/ffime-method-jpn-jpan.el`; `ffime--bind-scripts` is called in `ffime-input.el` for both keymaps.

## Documentation Review

No README, CHANGELOG or CI files exist in the repo. Constitution files are unchanged.
CI review: not applicable (no CI, build or release files in the repo)

## Documentation Updates

None needed. The Out of Scope line "Katakana and half-width input modes." in `specs/features/japanese-kana-conversion.md` was changed to point to this spec.
