---
title: User learning of candidate picks
kind: feature
status: done
version: 1
updated: 2026-12-16
---

## Problem / Motivation

Candidates come in dictionary order, so a word the user always picks (the second 你 homophone, a name) stays at the same place however often it is chosen. The roadmap item `user-learning` asked for personal frequency learning for candidate ranking.

## Acceptance Criteria

- Every method that offers candidates through the conversion composer learns the picks, unless it is listed in `ffime-learning-disabled-methods`.
- Picks are stored in one TSV file per method: `<ffime-learning-directory>/<method>-learned.tsv`. The default `ffime-learning-directory` is `ffime-data/learned/` under the user's Emacs directory (`locate-user-emacs-file`), not `ffime/`: `~/.emacs.d/ffime` is a symlink into the repository (see `specs/features/lang-emacs-wiring.md`). Columns: code, phrase, picks, last pick (seconds since 1970). The file starts with two `#` comment lines; reading skips `#` lines.
- The code is the reading derived from the parsed slots (for example `ni hao` or にほんご), not the typed keys, so a different key scheme for the same reading shares the picks.
- Ranking: candidates picked before for the code go first, ordered by dictionary score plus `ffime-learning-weight` (default 500) times the picks; the last pick breaks ties; the other candidates keep their order.
- A pick is counted when a candidate is committed by SPC, a digit or the top-up rule. Punctuation picks are not learned.
- The tables are written on `input-method-deactivate-hook` and on `kill-emacs-hook`, and only the tables that changed.
- The tone methods (`cmn-hans-tone`, `cmn-hant-tone`) are separate method ids, so they have their own tables and do not share picks with `cmn-hans`, `cmn-hant`.
- Tests never write the user's files: `tests/run-all.el` sets `ffime-learning-directory` to a temporary directory.

## Approach

Memory consulted: none — no memory.md exists yet

`ffime-learning.el` holds the table (a hash table from "code TAB phrase" to (picks . time)), loading and saving, `ffime-learning-record` and `ffime-learning-rerank`. Tables are shared per method id in `ffime-learning--by-method`.

The conversion composer (`engines/ffime-engine-conversion.el`) has a new slot `learning`. `ffime-conversion--refresh` reranks the candidate list with `ffime-learning-rerank`; `ffime-conversion--commit` and the top-up branch of `ffime-compose-key` call `ffime-learning-record`. `ffime-conversion--code` builds the code from the slots. The generic function `ffime-compose-attach-learning` (default: do nothing) is called by `ffime--activate` in `ffime-core.el` with the method id, and the conversion composer sets its `learning` slot from `ffime-learning-for`, which returns nil for a disabled method.

A punctuation pick is not learned because no slots exist then, the code is empty and `ffime-learning-record` ignores an empty code.

User decisions of 2026-12-16: store the picks in a TSV file per method; ranking is a count boost on top of the dictionary frequency; all dictionary methods learn, with an opt-out per method.

## Affected Areas

- `ffime-learning.el` (new)
- `engines/ffime-engine-conversion.el` (slot `learning`, `ffime-conversion--code`, `ffime-conversion--commit`, recording in the top-up branch, rerank in `ffime-conversion--refresh`, method `ffime-compose-attach-learning`)
- `ffime-composer.el` (generic function `ffime-compose-attach-learning`)
- `ffime-core.el` (`ffime--activate`)
- `tests/ffime-learning-test.el`
- `tests/run-all.el` (temporary learning directory)

## Out of Scope

- Pruning or forgetting old picks: the file grows without bound.
- Recency decay: the last pick time is used only as the tie-break.
- A command to clear the learned picks: delete the file (or edit it).
- Sharing picks between methods, including the tone methods and the plain method.
- Learning in composers that are not conversion composers.

## Implementation Notes

- `tests/ffime-learning-test.el` has 8 tests: `ffime-learning-picked-candidates-move-to-the-front`, `ffime-learning-more-picks-win`, `ffime-learning-empty-code-is-not-recorded`, `ffime-learning-file-round-trip`, `ffime-learning-disabled-method-has-no-table`, `ffime-learning-method-learns-and-remembers` (cmn-hans, `ni` then 2 picks 泥, then SPC gives 泥, also after a fresh load from the file) `ffime-learning-disabled-method-keeps-the-dictionary-order` and `ffime-learning-top-up-records-the-code-before-the-new-key` (ab X, abc Y, d Z, top-up on, typing `abcd` records `a b c` for Y and not `a b c d`).
- Defect found by the spec check and fixed: in the top-up branch of `ffime-compose-key` the pick was recorded after `ffime-conversion--refresh` had parsed the new key, so Y was learned under `a b c d` instead of `a b c`. The code is now taken before the new key is parsed (`previous-code`), and the new test above covers it.
- Unverified: the user has not tried learning by hand.
- Unverified: the behaviour of `input-method-deactivate-hook` and `kill-emacs-hook` outside the batch tests (the tests call `ffime-learning-save-all` directly).
- Unverified: the learned file grows without bound; no measurement of the size or the load time.

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)`; the count was 136 before this feature (8 new tests).
- Coverage gap: no by-hand check; no test of the hooks, of punctuation not being learned, or of the tie-break by last pick.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

Done so far: the test total in the Validation sections of the specs that cite it is refreshed to 144. `specs/roadmap.md` is unchanged.
