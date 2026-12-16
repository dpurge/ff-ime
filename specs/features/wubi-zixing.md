---
title: Wubi (zixing) input method
kind: feature
status: done
version: 2
updated: 2026-12-16
---

## Problem / Motivation

The user has a Wubi table (Wubi types a character or word as one to four letters) as a Quail copy (spec `quail-methods`; that copy has since been removed). They want Wubi as a dictionary-based method of this package, with the same data and behaviour, so that it uses the generic conversion composer, the candidate list and the dictionary loader like the other methods. The id `cmn-hans-wubi` follows the `<ISO 639-3>-<ISO 15924>` scheme.

## Acceptance Criteria

- The method `cmn-hans-wubi` exists (`methods/ffime-method-cmn-hans-wubi.el`). Its composer is made by `ffime-wubi-make-composer` in `engines/ffime-engine-wubi.el`.
- `dictionaries/cmn-hans-wubi.tsv` holds the data of the user's Quail table: 99,054 letter codes (1-4 letters: 25, 619, 5406, 93004) and 136,829 candidates, 61,220 of them multi-character words. The rank of a candidate inside its code is its frequency (1000, 999, ...), so the original order is kept.
- Digits pick candidates, SPC picks the first, RET commits the typed letters, DEL edits.
- A key that continues no code first commits the first candidate of the code typed so far, then starts the next code (option `top-up`).
- The Chinese, Japanese, sign and Wubi methods load their TSV through a loader that reads the file again only when it changed.
- `task test` and `task compile-check` pass.

## Approach

Memory consulted: none — no memory.md exists yet

The method uses the generic conversion composer with a character-level parser, `ffime-conversion-parse-characters` (new in `engines/ffime-engine-conversion.el`; `ffime-signs-parse` is now an alias of it), and a dictionary with separator `""`.

The dictionary was converted from the user's existing Wubi Quail table without losing data. The 18 punctuation keys of the original table (`, . * ' " : ; ? ! ( ) < > [ ] \ / -`) are NOT in this TSV; they are in `dictionaries/cmn-punctuation.tsv` and handled by the composer (spec `chinese-punctuation`; `ffime-wubi-make-composer` takes the punctuation file as an optional argument).

The Quail copy was first renamed `cmn-hans-wubi-quail`, because the id `cmn-hans-wubi` now belongs to the dictionary method, and then removed from `quail/` and from `ffime-quail.el`: there is no Quail copy of Wubi any more. The header of `dictionaries/cmn-hans-wubi.tsv` keeps the original authors' notice (Copyright Yuwen Dai, William Xu, Zhitao Gong; GNU General Public License version 3 or later), because the data is derived from their table.

New composer option `top-up` (slot of `ffime-conversion-composer`): a key that continues no code first commits the first candidate of the code typed so far, then starts the next code. This is what the Quail table did by itself. It is enabled for Wubi only.

New `ffime-dictionary-load-tsv-cached` (`ffime-dictionary.el`): reloads a TSV only when its modification time or size changed. The Wubi table takes about 1.4 s to index, so the Chinese, Japanese, sign and Wubi methods now use the cached loader. Editing a TSV and switching the method off and on still reloads it.

Punctuation is a separate feature: see the spec `chinese-punctuation`.

## Affected Areas

- `methods/ffime-method-cmn-hans-wubi.el`
- `engines/ffime-engine-wubi.el`
- `engines/ffime-engine-conversion.el` (`top-up`, `ffime-conversion-parse-characters`)
- `engines/ffime-engine-signs.el` (alias `ffime-signs-parse`, cached loader)
- `ffime-dictionary.el` (`ffime-dictionary-load-tsv-cached`)
- `methods/ffime-method-cmn.el`, `methods/ffime-method-jpn-jpan.el` (cached loader)
- `dictionaries/cmn-hans-wubi.tsv`
- `ffime-quail.el` and `quail/` (the Wubi Quail copy was removed)
- `tests/ffime-wubi-test.el`

## Out of Scope

- Auto-commit of a unique fourth code.
- Word-code learning and user frequency: learning of picks is built later, see `specs/features/user-learning.md`; word-code learning is not built.
- The z wildcard key.
- Wubi for Traditional Han.
- Switching between the 86 and 98 variants.

## Implementation Notes

- Implemented as described in Approach; files are listed under Affected Areas.
- `tests/ffime-wubi-test.el` has eight tests: `ffime-top-up-commits-first-candidate-when-no-code-continues`, `ffime-top-up-is-off-by-default`, `ffime-top-up-needs-candidates-before`, `ffime-dictionary-cache-reloads-only-when-the-file-changes`, `ffime-wubi-table-keeps-the-original-order`, `ffime-wubi-composer-picks-and-tops-up`, `ffime-wubi-ret-commits-the-letters-and-backspace-edits`, `ffime-wubi-method-end-to-end`.
- The TSV counts were checked by counting the non-comment lines of `dictionaries/cmn-hans-wubi.tsv`: 136,829 lines, 99,054 distinct codes, 61,220 phrases longer than one character.
- Later change (2026-12-16): the Quail copy of Wubi was removed (46 files left in `quail/`); the 18 punctuation keys moved to `dictionaries/cmn-punctuation.tsv`, read by `methods/ffime-method-cmn-hans-wubi.el` and passed to `ffime-wubi-make-composer`. The count of 136,829 candidates and 99,054 codes was re-checked on the TSV after that change (non-comment lines and distinct first columns).
- Unverified: the user has not tried `cmn-hans-wubi` by hand (`task try`, `C-\ cmn-hans-wubi`, type `afcn` then SPC gives 靶; `afcn` then 2 gives 鞍马; `afcnq` commits 靶 and starts `q`); whether the rank-based frequency feels right for completions of shorter codes.
- The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)`.
- `task compile-check`: ran `batch-byte-compile` over `ffime-*.el engines/*.el methods/*.el phraseforge-ime.el` and removed the `.elc` files; no warnings were printed in the tail of the output I read.
- Coverage gap: no hand test of the method (see Implementation Notes).
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

No documentation other than this spec was changed for this feature.
