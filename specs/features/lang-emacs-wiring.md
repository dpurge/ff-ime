---
title: Wire ff-ime into lang-emacs
kind: feature
status: done
version: 1
updated: 2026-12-16
---

## Problem / Motivation

The editor configuration in the separate repository `lang-emacs` had its own copy of the input methods (`src/dpurge/ime/`) and used pyim for Chinese. The input methods now live in ff-ime, so lang-emacs must load them from there, and the field configuration must use the ff-ime method ids.

## Acceptance Criteria

- Install for development is a symlink `~/.emacs.d/ffime` pointing to the ff-ime repository root, made by `task install` in ff-ime (symlink; `task uninstall` removes it; `task doctor` checks that the link exists, points at the repository and that `phraseforge-ime` loads through it and registers `cmn-hans`). On Windows the same tasks use PowerShell and `%APPDATA%\.emacs.d`.
- lang-emacs only requires `phraseforge-ime` (`src/dpurge.el` adds `~/.emacs.d/ffime` to `load-path`); its `task doctor` checks that the `ffime` link exists and tells the user to run `task install` in ff-ime when it does not.
- `phraseforge-ime.el` adds its own `engines/` and `methods/` directories to `load-path`, so the one entry for the repository or the symlink is enough.
- `src/dpurge/dpurge-ime-config.el` uses ids of the form `<lang>-<script>` (`ara-arab`, `jpn-jpan`, `kor-kore`, `hin-deva`, `sux-xsux`, `egy-egyp`, ...). Transcription fields use `sem-latn`, `inc-latn`, `cmn-latn` and `sux-latn`.
- Chinese phrase fields use `cmn-hans` and `cmn-hant`, the transcription field `cmn-latn`; pyim is removed from the lang-emacs startup and configuration.
- The `:input-method-file` keys and `dpurge-field-load-input-method` are removed from lang-emacs.
- `korean-ipa-romaja` is replaced by `kor-kore`.
- The old `src/dpurge/ime/` is moved to `old/ime/` in lang-emacs.
- A lang-emacs test checks that every id in the configuration is a registered ff-ime method; it is skipped when ff-ime is not on the load path.
- The learned picks are not written under `~/.emacs.d/ffime` (a symlink into the repository): the default `ffime-learning-directory` is `~/.emacs.d/ffime-data/learned/`.

## Approach

Memory consulted: none — no memory.md exists yet

Slice A in ff-ime: the `install`, `uninstall` and `doctor` tasks in `Taskfile.yml`, the self-locating `load-path` in `phraseforge-ime.el`, and the learning directory in `ffime-learning.el`. Slice B in lang-emacs: the config, field and startup changes above. lang-emacs is its own repository; ff-ime does not know about it, and lang-emacs only requires `phraseforge-ime`.

User decisions of 2026-12-16: install for development is the symlink `~/.emacs.d/ffime` to the repository root, owned by ff-ime's `task install`; the Chinese phrase fields switch to `cmn-hans` and `cmn-hant` now (the sample dictionaries are small until the user extends them); the old `src/dpurge/ime` moves to `old/ime`; a PowerShell branch is added although it cannot be run here; the user commits manually.

## Affected Areas

In ff-ime:
- `Taskfile.yml` (`install`, `uninstall`, `doctor`)
- `phraseforge-ime.el`
- `ffime-learning.el` (default `ffime-learning-directory`)

In lang-emacs (separate repository, `/Users/jprusaczyk/Documents/Sources/DPurge/lang-emacs`):
- `src/dpurge.el`, `src/dpurge/dpurge-fields.el`, `src/dpurge/dpurge-ime-config.el`
- `test/dpurge/ime-test.el`, `Taskfile.yml` (`doctor`), `README.md`, `AGENTS.md`
- `old/ime/` (moved from `src/dpurge/ime/`)

## Out of Scope

- Making the sample dictionaries large: Chinese typing has fewer candidates than pyim until the user extends them.
- Running Emacs interactively or a full `dpurge.el` startup (package installs need network).

## Implementation Notes

- Verified by the assistant, ff-ime: `task install`, `task doctor` and `task uninstall` against a scratch HOME (not the real `~/.emacs.d`); `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:38:25+0100, 6.430523 sec)`.
- Verified, lang-emacs, re-run when this spec was written: with `-L ../ff-ime`, `Ran 162 tests, 162 results as expected, 0 unexpected`; without ff-ime on the path, `Ran 162 tests, 161 results as expected, 0 unexpected, 1 skipped` (the skipped test is `dpurge-ime-config-references-registered-ff-ime-methods`).
- Verified in a batch check (reported by the implementer, not re-run here): switching the fields phrase, transcription and grammar sets `cmn-hans`, `cmn-latn` and none.
- Unverified: live Emacs behaviour; the full startup of `dpurge.el`; the Windows (PowerShell) branches of the ff-ime and lang-emacs tasks, which cannot be run here; typing Korean, Japanese and Chinese by hand; the 22 old test assertions that were rewritten mechanically to the new ids.
- Known limit: the sample dictionaries are small, so Chinese candidates are fewer than with pyim until the user extends them.

## Validation

- ff-ime `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:38:25+0100, 6.430523 sec)`; the count is unchanged by this feature.
- lang-emacs batch tests: see Implementation Notes (162 with ff-ime on the path, 161 plus 1 skipped without).
- Coverage gap: no by-hand check, no run of the Windows branches.
- lang-emacs (separate repository), run on 2026-12-16 14:38: with `-L ../ff-ime` `Ran 162 tests, 162 results as expected, 0 unexpected`; without ff-ime `Ran 162 tests, 161 results as expected, 0 unexpected, 1 skipped`.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: this spec against `Taskfile.yml`, `phraseforge-ime.el`, `ffime-learning.el`, `src/dpurge.el` and `src/dpurge/dpurge-ime-config.el` in the two repositories. lang-emacs `README.md` and `AGENTS.md` were read for the lines that mention the wiring, not checked line by line.
CI review: not applicable (neither ff-ime nor lang-emacs has a `.github` directory; checked with `ls`).

## Documentation Updates

Done so far: `specs/features/user-learning.md` states the new default learning directory. lang-emacs documents the wiring in its own `README.md` and `AGENTS.md` (changed by the implementation, in the other repository); those texts were not reviewed against the code beyond reading them.
