---
title: More Japanese sentence candidates (several cuts, partial cover, another word per slot)
kind: feature
status: done
version: 1
updated: 2026-12-17
branch: main
---

## Problem / Motivation

Only the single best full-cover chain was offered as a sentence candidate. A reading with one unknown word got no sentence candidate. There was no way to pick another homophone inside a sentence.

## Acceptance Criteria

- `ffime-segment-n-best (dictionary units count &optional allow-unknown)` keeps the COUNT best paths per lattice node, ordered by (fewest unknown units, fewest words, highest frequency sum).
- With ALLOW-UNKNOWN a unit that no word covers becomes a literal pseudo-entry (metadata `:pos "unknown"`), neighbouring unknown units are merged, and a chain needs at least one real word.
- When one word covers the whole reading no chains are returned (the plain lookup has it; otherwise に|本 would appear next to 日本).
- `ffime-segment` is `(car (ffime-segment-n-best dictionary units 1))`; its behaviour is unchanged.
- `ffime-kana--segmentation` returns (BEST . OTHERS): up to 3 full-cover chains (constant `ffime-kana--chain-count`), else the best partial chain. OTHERS are the other cuts, then variants of the best chain with one word replaced by a homophone (`ffime-kana--chain-variants`, at most 6, constant `ffime-kana--variant-limit`).
- Candidate order in `ffime-convert`: dictionary exact entries, best sentence, hiragana, katakana, other cuts and word variants, completions.
- Probes through the `jpn-jpan` composer with the real dictionary: kisyanokisya gives 1.記者の記者 2.きしゃのきしゃ 3.キシャノキシャ 4.汽車の記者 5.記者の汽車; watashihamizuwonomimasendeshitakedoshizukadeshita gives 1.私は水を飲みませんでしたけど静かでした (けど is kept as literal kana, partial cover); 0.03 s for 50 keys.

## Approach

Memory consulted: none (no memory.md)

- `engines/ffime-engine-segment.el`: `ffime-segment-n-best` keeps the COUNT best paths per lattice node; `ffime-segment` calls it with 1.
- `engines/ffime-engine-kana.el`: `ffime-kana--segmentation` builds (BEST . OTHERS) from `ffime-segment-n-best` and `ffime-kana--chain-variants`; `ffime-convert` places the candidates in the order listed above.
- The ranking of cuts is by word count and frequency only.

## Affected Areas

- `engines/ffime-engine-segment.el`
- `engines/ffime-engine-kana.el`
- `tests/ffime-segment-test.el`
- `specs/features/japanese-segmentation.md` (Out of Scope lines)

## Out of Scope

- An editing UI: moving a word boundary with keys, committing the first words of a sentence and continuing.
- Connection tables and Viterbi (no data).
- Verb class guessing.
- A hand test (`task try`, `C-\` `jpn-jpan`, type kisyanokisya, expect 記者の記者 first and 汽車の記者 further down the list).

## Implementation Notes

Done in one slice on `main`; nothing is committed.

Tests in `tests/ffime-segment-test.el`: `ffime-segment-n-best-lists-other-cuts`, `ffime-segment-partial-cover-keeps-unknown-units`, `ffime-kana-sentence-offers-another-word-for-a-slot`, `ffime-kana-partial-sentence-is-a-candidate` (plus helpers). The existing test `ffime-kana-convert-order` caught the に|本 problem and passes.

Unverified: not tried by hand in an interactive Emacs; the ranking of cuts is by word count and frequency only.

## Validation

- Before the slice: 158 tests. After: `task test` printed `Ran 162 tests, 162 results as expected, 0 unexpected`; 0 skipped.
- `task compile-check`: no warnings.
- Call sites (all non-test): `ffime-segment-n-best` is used by `ffime-segment` and `ffime-kana--segmentation`; `ffime-kana--chain-variants` by `ffime-kana--segmentation`; `ffime-kana--segmentation` by `ffime-convert`.

## Documentation Review

No README or CHANGELOG exists in the repo. Constitution files are unchanged.
CI review: not applicable (no CI, build or release files in the repo)

## Documentation Updates

`specs/features/japanese-segmentation.md`: the Out of Scope lines for sentence editing, several chains and partial cover now say what is built in this spec and what is not.
