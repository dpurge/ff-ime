---
title: Historical sign input methods (Sumerian cuneiform, Egyptian hieroglyphs)
kind: feature
status: done
version: 1
updated: 2026-12-16
---

## Problem / Motivation

The user types historical scripts. The old Sumerian Quail table cannot be used for it (see Approach: 324 of its 326 rules have no sign), and there was no method for Egyptian hieroglyphs. A dictionary-driven method gives candidates, completion and sign names, as the other conversion methods do.

## Acceptance Criteria

- Two methods are registered: `sux-xsux` (Sumerian cuneiform) and `egy-egyp` (Egyptian hieroglyphs).
- Typing a code and pressing SPC commits the first candidate; for example `a1` gives the sign A1 in `egy-egyp`, and `an` gives the sign AN in `sux-xsux`.
- Candidates are the exact matches first, then the completions of the typed prefix. Each candidate shows its annotation, or else its entry code, after the phrase.
- Candidates are picked with Shift+1 .. Shift+9; `=` and `-` page; the page size is 9.
- A phrase may be any string (several signs), and the entry metadata survives onto the candidate.
- An unknown code commits the typed letters.
- Entries with equal frequency are ordered by code in natural order (A2 before A10).
- `task test` and `task compile-check` pass.

## Approach

Memory consulted: none — no memory.md exists yet

A sign method is the generic conversion composer with a character-level parser (case folded) and a dictionary with the separator `""`, so the trie gives prefix completion. Candidates are the exact matches, then the completions. The candidate list shows the annotation or else the entry code after each phrase (`show-labels`).

Digits are part of the codes (`a2`, `A10`), so the candidates are picked with Shift+1 .. Shift+9 (`!@#$%^&*(`). This is the new composer slot `select-keys`; its default stays 1-9 for the other methods. SPC picks the first candidate; `=` and `-` page.

Dictionary changes: a new optional 6th TSV column `metadata` (`key=value;key=value`, read into a plist); entries with equal frequency are now ordered by code in natural order through `string-version-lessp`, so the order no longer depends on hash order.

Data:

- `dictionaries/egy-egyp.tsv`: 1072 signs generated from the Unicode character names of U+13000..U+1342F in Emacs 31.1 (A001 gives code `a1`, annotation `A1`, metadata `gardiner=A1`; AA001 gives `aa1`, `Aa1`). The transcription column is empty; phonetic values are to be added by hand.
- `dictionaries/sux-xsux.tsv`: 21 sample rows. The readings equal the Unicode sign name in lower case (for example `an`, `ki`, `lugal`, `e2`), plus `a` and `dijir` from the user's old table. The signs were looked up by Unicode sign name, so the glyphs are correct, but the readings are the assistant's assumption and have not been checked by a Sumerologist.

Data defect in the user's original Sumerian Quail table (`sux.el` in the user's separate configuration): 324 of its 326 rules have an empty sign (`""`); only `a` and `dijir` still have a glyph. The copy was renamed `sux-xsux-quail` (`quail/sux-xsux-quail.el`, row in `ffime-quail.el` updated) because the id `sux-xsux` now belongs to the dictionary method (see the spec `quail-methods`). The user must recover the missing signs from a source list; this is not possible from the repository. The user was asked.

## Affected Areas

- `methods/ffime-method-sux-xsux.el`, `methods/ffime-method-egy-egyp.el`, `methods/ffime-method-signs.el` (`ffime-signs-register`)
- `engines/ffime-engine-signs.el` (`ffime-signs-parse`, `ffime-signs-make-composer`)
- `engines/ffime-engine-conversion.el` (slot `select-keys`)
- `ffime-dictionary.el` (metadata column, ordering), `ffime-candidates.el` (metadata on the candidate)
- `dictionaries/sux-xsux.tsv`, `dictionaries/egy-egyp.tsv`
- `quail/sux-xsux-quail.el`, `ffime-quail.el`, `phraseforge-ime.el`
- `tests/ffime-signs-test.el`, `tests/fixtures/sux-fixture.tsv` (frozen copy)

## Out of Scope

- Hieroglyphic layout, grouping and format controls (U+13430 and later).
- The full Sumerian sign list.
- Phonetic values for hieroglyphs.
- Readings lists with several signs per reading, beyond what the user adds to the TSV.
- Recovering the missing signs of `sux-xsux-quail` (see the spec `quail-methods`).

## Implementation Notes

- Both methods are implemented as described in Approach; each method file is one `ffime-signs-register` call (ids `sux-xsux` with language `sux`, `egy-egyp` with language `egy`).
- Row counts checked by counting the non-comment lines: `egy-egyp.tsv` 1072, `sux-xsux.tsv` 21.
- `tests/ffime-signs-test.el` has 10 tests.
- Unverified: the user has not tried either method by hand (`task try`, then `C-\ egy-egyp`, type `a1`, then SPC; `C-\ sux-xsux`, type `an`, then SPC). How the signs render depends on the user's fonts. The Sumerian readings are unchecked (see Approach).

The user approved the implementation so far on 2026-12-16 (after trying the input methods by hand, with some fonts not available in their Emacs).

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)` (the count was 96 at this slice).
- `task compile-check`: ran `batch-byte-compile` over `ffime-*.el engines/*.el methods/*.el phraseforge-ime.el`, exit 0, no warnings printed, and removed the `.elc` files.
- Coverage gap: no test of real typing in a live Emacs session; rendering is not tested.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

No documentation other than this spec was changed for this feature.
