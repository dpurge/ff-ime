---
title: Copied Quail input methods
kind: feature
status: done
version: 5
updated: 2026-12-16
---

## Problem / Motivation

The user has Quail input methods (Quail is the input-method framework of Emacs core) in a separate Emacs configuration. They asked to copy them into this package so that all input methods live in one place. The user then allowed renaming them, so the ids follow the `<ISO 639-3>-<ISO 15924>` scheme of the user's field configuration.

## Acceptance Criteria

- `quail/` holds 46 `.el` files copied from the user's existing methods. Content is verbatim except three things: the file name, the first argument of `quail-define-package`, and the `provide` symbol, which were renamed to the new id. Examples: `rus` became `rus-cyrl`, `ara` became `ara-arab`, `zho-pinyin` became `cmn-latn`. The Wubi table is not among them: it was removed from `quail/` once its data lived in `dictionaries/cmn-hans-wubi.tsv` (spec `wubi-zixing`).
- `ffime-quail.el` defines the table `ffime-quail-methods` of `(ID TITLE DESCRIPTION)` rows and the function `ffime-quail-register`. The function puts `quail/` on `load-path` and calls `register-input-method` with `quail-use-package`, so each file loads on first activation.
- The table has 46 rows, one per file; there is no data file without a row.
- Every working method activates with `activate-input-method`, and its Quail package name equals its id.
- `rus-cyrl` turns the key `a` into `а`.
- All 46 methods activate in the tests; there is no exclusion list. `bel-cyrl` and `chu-cyrl` were repaired in the copy (see Approach).

## Approach

Memory consulted: none — no memory.md exists yet

The files are copied, not rewritten, so each method behaves as it did in the original configuration. `ffime-quail.el` keeps one row per method and registers lazily, so start-up does not load 46 files. The id is the file name without `.el` and the first argument of `quail-define-package`; the test checks that the package name equals the id.

Two original files had defects that made them fail to load ("Invalid Quail key" and "Invalid Quail map"). Their copies were repaired:

- `bel-cyrl`: the original rules were written `("a", "а"),`; the comma is unquote in Lisp. The user said they fixed it, but the original `bel.el` in the user's separate configuration (last saved Dec 7, also through the `~/.emacs.d/dpurge` symlink) still has the commas. So the copy `quail/bel-cyrl.el` was fixed mechanically: commas removed, 64 rules. The original was NOT touched. Open: the user should confirm their own fix.
- `chu-cyrl`: per the user, the keys for Ж and ж are `Zh` and `zh` (applied in the copy). The original has 69 rules with an empty key, of which only 44 worked. The other 67 empty-key rules were commented out in the copy with the marker `;; no key yet: ` (lines kept) so that the file loads; 46 rules are active now. Open: the user must supply keys for those 67 letters and marks.

The test exclusion list `ffime-quail-test--known-broken` was removed, so the activation test covers all 46 methods.

Naming choices: the user CONFIRMED all the renames, which are:

- `greek-polytonic` became `grc-grek-polytonic`.
- `hin` became `hin-deva-quail`, because `hin-deva` is the new composer (spec `devanagari-composer`).
- `semitic-postfix` became `sem-latn` and `indic-postfix` became `inc-latn` (ISO 639-5 family codes).
- `sux-transcription` became `sux-latn`; `sux` became `sux-xsux-quail` (file `quail/sux-xsux-quail.el`, row in `ffime-quail-methods` updated), because the id `sux-xsux` now belongs to the dictionary method of the spec `historical-signs`.
- `wubi` was first renamed `cmn-hans-wubi-quail`, because the id `cmn-hans-wubi` now belongs to the dictionary method of the spec `wubi-zixing`. That Quail copy (`quail/cmn-hans-wubi-quail.el` and `quail/cmn-hans-wubi-quail-rules.el`, row in `ffime-quail-methods`) has since been removed: the dictionary method has the same data, and the original authors' GPL notice is kept in the header of `dictionaries/cmn-hans-wubi.tsv`.

Data defect in `sux-xsux-quail`: 324 of its 326 rules have an empty sign (`""`) in the user's original table (`sux.el` in the user's separate configuration); only `a` and `dijir` still have a glyph. The copy keeps the rules verbatim. The user must recover the missing signs from a source list, which is not possible from this repository; the user was asked.

Open questions: the user's confirmation of their own `bel` fix, the keys for the 67 `chu-cyrl` rules marked `;; no key yet: `, and the missing signs of the 324 `sux-xsux-quail` rules.

## Affected Areas

- `quail/` (46 files)
- `ffime-quail.el`
- `phraseforge-ime.el`
- `tests/ffime-quail-test.el`

## Out of Scope

- Rewriting the content of any Quail method.
- Supplying keys for the 67 commented-out `chu-cyrl` rules (the user must give them).
- The old names in the user's original configuration.
- Recovering the 324 missing signs of `sux-xsux-quail` (the user must supply a source list).

## Implementation Notes

- `quail/` contains 46 files; `ffime-quail-methods` has 46 rows (checked by listing the directory and counting the rows in `ffime-quail.el`). The Wubi Quail copy (`cmn-hans-wubi-quail` and its rules file) was removed; `tests/ffime-quail-test.el` needed no change, because it reads the table and the directory.
- `tests/ffime-quail-test.el` has four tests (no exclusion list): `ffime-quail-every-file-has-a-row`, `ffime-quail-every-method-activates`, `ffime-quail-transliterates`, `ffime-quail-package-name-matches-file-name`.
- Unverified: the transliteration output of methods other than `rus-cyrl`; the user has not yet tried any copied method inside this package; the codes `sem-latn` and `inc-latn`; whether the mechanical `bel-cyrl` repair matches the user's own fix.

The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)`. This count covers all `tests/*-test.el`, including the four quail tests, which activate all 46 methods.
- `task compile-check`: ran `batch-byte-compile` over `ffime-*.el engines/*.el methods/*.el phraseforge-ime.el`, printed no warnings, and removed the `.elc` files. Not re-run after the Wubi copy was removed.
- Coverage gap: transliteration is checked only for `rus-cyrl`; the repaired `bel-cyrl` and `chu-cyrl` are checked only for loading and activation.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

No documentation other than this spec was changed for this feature.
