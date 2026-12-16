---
title: Input-method engine and Hangul composer
kind: feature
status: done
version: 3
updated: 2026-12-16
---

## Problem / Motivation

Quail cannot express stateful composition (Hangul, Devanagari) or dictionary conversion. The project needs its own engine with a key loop, preedit display and a composer interface that later languages reuse.

## Acceptance Criteria

All met; verified with `task test`.

- The key loop reads key sequences itself through a method-specific keymap, so Backspace, RET, SPC and C-g work.
- The preedit is shown by an overlay only; the buffer is untouched while composing. The candidate list is not part of the overlay (it is shown in the echo area, see the Shuangpin spec).
- The composer interface is 5 generics in `ffime-composer.el`.
- A toy composer proves the engine.
- The Dubeolsik Korean method id is `kor-kore-kbd` (`<ISO 639-3>-<ISO 15924>` plus a `-kbd` suffix for the keyboard layout); the demo method keeps the name `ffime-toy`.
- The Hangul Dubeolsik composer composes syllables by Unicode arithmetic with no syllable table. It supports compound vowels and finals, carries a final consonant to the next syllable, and backspaces per jamo.
- Space and Return pass through for Hangul via `ffime-minimal-mode-map`.

## Approach

Memory consulted: none — no memory.md exists yet

A modal `read-key-sequence` loop runs inside `input-method-function`, with `overriding-terminal-local-map` bound and `input-method-function` bound to nil. The composer holds the raw jamo list; parse and render derive the syllable from it. The `ffime-method` struct has a per-method keymap slot.

## Affected Areas

- `ffime-composer.el`
- `ffime-input.el`
- `ffime-display.el`
- `ffime-core.el`
- `engines/ffime-engine-toy.el`
- `engines/ffime-engine-hangul.el`
- `methods/ffime-method-toy.el`
- `methods/ffime-method-kor-kore-kbd.el` (method id `kor-kore-kbd`)
- `phraseforge-ime.el`
- `tests/ffime-test.el`
- `tests/ffime-hangul-test.el`
- `Taskfile.yml`

## Out of Scope

Hanja conversion, Devanagari, pinyin, dictionaries, candidates, learning.

## Implementation Notes

Slice 1 (engine and toy composer) and slice 2 (Hangul) are implemented.

The user tried slice 1 by hand with `task try` and confirmed it works. The user also retested Hangul by hand and confirmed it works.

Fix found during the Hangul retest: the preedit display now shows the already finished syllables together with the open syllable. The change is in `ffime-run-session` in `ffime-input.el` (it displays the session output followed by the composer preedit). It is covered by the test `ffime-hangul-display-keeps-finished-syllables-visible` in `tests/ffime-hangul-test.el`.

Unverified:

- Cursor position next to the overlay preedit.
- Real-keyboard C-g (tests cover only the bound-key path).
- Minibuffer behaviour (keys pass through while any overriding keymap is active).

Later change: method ids now follow `<ISO 639-3>-<ISO 15924>`; the Korean method was then `kor-kore`. It has since been renamed `kor-kore-kbd` (file `methods/ffime-method-kor-kore-kbd.el`). `ffime-display.el` now also has `ffime-display-status` (echo area, no *Messages* logging, cleared at the end of a session) and `ffime-input.el` calls both display functions; the overlay shows only the preedit. The user has NOT yet re-tried the echo-area display; it is unverified by hand.

Later change (2026-12-16): the Dubeolsik method is now `kor-kore-kbd`; behaviour is unchanged. The id `kor-kore` now belongs to the romanization method (see `specs/features/hangul-romanization.md`). The composer's jamo-feeding step was extracted into `ffime-hangul--feed` in `engines/ffime-engine-hangul.el` and is shared with the romanization engine.

Done later: slice 3 (dictionary trie / shuangpin), see `specs/features/shuangpin-pinyin.md`.

The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)` (the run covers all `tests/*-test.el`, including the later slices). It was 46 tests at the time of the Shuangpin slice.
- `task compile-check`: no warnings (output contained no "warning" line).
- Hangul retested by hand by the user: works.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

No documentation other than this spec was changed for this feature.
