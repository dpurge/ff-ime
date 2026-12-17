---
title: Japanese sentence segmentation
kind: feature
status: done
version: 1
updated: 2026-12-16
---

## Problem / Motivation

The kana converter looks up the whole typed reading. A reading that is several words, such as `watashihagakuseidesu`, finds nothing in the dictionary, so the user gets only hiragana and katakana. This is slice 1 of the roadmap item `japanese-morphology`: cut the reading into dictionary words and offer the result as a candidate.

## Acceptance Criteria

- `ffime-segment` (`engines/ffime-engine-segment.el`) takes a dictionary and a list of units and returns the best chain of entries that spells all units, or nil.
- "Best" means fewest words first, then the highest sum of the frequency column. No connection tables. For each word the most frequent entry of that reading is used.
- A chain needs at least two entries; a reading that is one word is a plain dictionary lookup and `ffime-segment` returns nil for it. Partial cover returns nil.
- A typed reading that is several words gets one extra candidate (the best chain), placed after the exact dictionary matches and before the plain hiragana and katakana candidates. Example: `watashihagakuseidesu` gives 私は学生です (は is typed `ha`).
- The candidate has source `segmentation`, the words' transcriptions joined by a space, and the words joined by `|` as annotation.
- Grammar words (11 rows with metadata `pos=particle` or `pos=auxiliary`: は が を の に で と も か です ます) live in `dictionaries/jpn-jpan.tsv`; the fixture `tests/fixtures/jpn-fixture.tsv` carries the same rows.

## Approach

Memory consulted: none — no memory.md exists yet

The search is a shortest-path pass over a lattice. The nodes are the positions between units; an edge is a dictionary word that starts at a node, and the trie's common-prefix lookup lists all such words at once. Each node keeps the best (word count, frequency sum, path) that reaches it. `ffime-segment` knows nothing about kana or keys.

`ffime-kana--segmentation-candidates` in `engines/ffime-engine-kana.el` wraps the chain into one candidate, and `ffime-convert` for `ffime-kana-converter` inserts it between the exact matches and the hiragana candidate.

User decisions of 2026-12-16: segment only, no conjugation yet (conjugation followed in `specs/features/japanese-conjugation.md`); best chain by fewest words, then frequency sum, only the frequency column; grammar words are rows of `jpn-jpan.tsv`.

## Affected Areas

- `engines/ffime-engine-segment.el`
- `engines/ffime-engine-kana.el` (`ffime-kana--segmentation-candidates`, `ffime-convert`)
- `dictionaries/jpn-jpan.tsv` (11 grammar rows)
- `tests/fixtures/jpn-fixture.tsv`
- `tests/ffime-segment-test.el`
- `specs/features/japanese-kana-conversion.md` (Out of Scope line points here)

## Out of Scope

- Conjugation and inflected forms (the roadmap item `japanese-morphology` stays; slice 2 is `specs/features/japanese-conjugation.md`).
- Sentence editing: choosing another word per slot is built as extra candidates in `specs/features/japanese-sentence-candidates.md`; a real editing UI (moving a boundary with keys, committing the first words of a sentence and continuing) is NOT built.
- Several chains: built in `specs/features/japanese-sentence-candidates.md` (several cuts are offered as extra candidates, not only the best one).
- Partial cover: built in `specs/features/japanese-sentence-candidates.md` (a reading with unknown words keeps them as literal kana in the best partial chain).
- Connection tables and costs beyond the frequency column.

## Implementation Notes

- Files: `engines/ffime-engine-segment.el` (47 lines), `ffime-kana--segmentation-candidates` and the changed `ffime-convert` in `engines/ffime-engine-kana.el`, `tests/ffime-segment-test.el`; 11 grammar rows in `dictionaries/jpn-jpan.tsv`, mirrored in `tests/fixtures/jpn-fixture.tsv`.
- `tests/ffime-segment-test.el` has 4 tests: `ffime-segment-fewest-words-first`, `ffime-segment-frequency-breaks-ties`, `ffime-segment-needs-full-cover`, and the end-to-end `ffime-kana-sentence-is-a-candidate` (candidates `1.私は学生です 2.わたしはがくせいです 3.ワタシハガクセイデス`, SPC commits 私は学生です).
- When this slice was written the dictionary and the fixture each had 39 data lines (lines that are neither comments nor blank); the later slice `specs/features/japanese-conjugation.md` added the row する and six adjective rows (46 now) and comment lines.
- Unverified: the user has not tried it by hand and chose to skip manual testing this time. Command: `task try`, then `C-\` `jpn-jpan`, type `watashihagakuseidesu` and expect 私は学生です as candidate 1.
- Unverified: the frequencies of the grammar rows (all 1000) and the Hepburn transcriptions are the assistant's and have not been checked by a native speaker.

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)`; the count was 120 before this slice (4 new tests) and 124 right after it; later slices raised it to 131.
- Coverage gap: no by-hand check.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

Done so far: `specs/features/japanese-kana-conversion.md` Out of Scope line points to this spec; the test total in the Validation sections of the specs that cite it is refreshed to 144. `specs/roadmap.md` (changed in its version 2, approved by the user on 2026-12-16; it is at version 5 now): the `japanese-morphology` line in Later then described conjugation and inflected forms (slices 2+) and pointed to this spec; later versions updated the line.
