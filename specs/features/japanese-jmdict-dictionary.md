---
title: Large Japanese dictionary from JMdict (local generated file, fallback loading)
kind: feature
status: done
version: 1
updated: 2026-12-17
branch: main
---

## Problem / Motivation

The Japanese dictionary (`dictionaries/jpn-jpan.tsv`) had 72 rows, so most words were missing (for example 読む). The user said all dictionaries must be local files and allowed downloading an open dictionary; the user edits `dictionaries/jpn-jpan.tsv` by hand, so that file must stay theirs.

## Acceptance Criteria

- Source and licence (read from https://www.edrdg.org/edrdg/licence.html on 2026-12-17): JMdict (EDRDG, Electronic Dictionary Research and Development Group) is licensed Creative Commons Attribution-ShareAlike 4.0. The generated TSV is a derivative, carries an attribution header and must be shared under the same licence.
- The repo downloads nothing at run time. `http://ftp.edrdg.org/pub/Nihongo/JMdict_e.gz` (10,645,111 bytes, JMdict created 2026-12-17, 219,533 entries) was downloaded once, by the assistant, into a scratch directory outside the repo.
- `scripts/jmdict-to-tsv.el` (Emacs Lisp, offline, batch, about 18 s) is run as `task dictionary-jmdict -- PATH/JMdict_e` (Taskfile.yml; the input is the unpacked XML, not the .gz) and writes `dictionaries/jpn-jpan-jmdict.tsv`: 38,702 rows, 2.4 MB, with a header holding the attribution, the source date and the counts.
- Conversion rules:
  - Only common words (entries with ke_pri/re_pri tags) are kept.
  - Frequency comes from the priority tags: nf01 = 1000 falling by 15 per band to a floor of 300; ichi1/news1/spec1/gai1 = 300; level 2 tags = 100.
  - Rare spellings are skipped when a spelling tagged common exists; a word none of whose spellings is tagged common is offered as kana only.
  - Katakana readings are typed in hiragana (コーヒー has code こーひー).
  - Nouns that take する also get a row for the suru verb (勉強する).
  - `pos` metadata comes from the first sense: v1, v5*, v5k-s, vs-i/vs-s, vk, adj-i, adj-ix (reading ending いい gives adj-ii, otherwise adj-i), adj-na. A row whose class `ffime-conjugation-forms` rejects keeps no pos. There are 7,972 verb rows.
  - No transcription column (JMdict has none; transcription is not displayed for Japanese).
  - Annotation is up to 3 glosses of the first sense, at most 60 characters.
- `ffime-dictionary-load-tsv` and `ffime-dictionary-load-tsv-cached` (ffime-dictionary.el) take `:fallback-files`: they are read after the main file when readable, a row whose code and phrase the main file already has is skipped, so the user's `jpn-jpan.tsv` wins; the cache stamps cover all files. `methods/ffime-method-jpn-jpan.el` passes `dictionaries/jpn-jpan-jmdict.tsv` as a fallback (the file is optional). The header comment of `jpn-jpan.tsv` says its rows win.
- Conjugation: adj-ii also accepts いい compounds written with 良い/よい (reading かっこよくない, phrase 格好良くない).
- Probes through the `jpn-jpan` composer with the real dictionary: kyouhatenkigaiidesune gives 1.今日は天気がいいですね; watashihanihongowobenkyoushiteimasu gives 1.私は日本語を勉強しています; kireinahonwoyomimashou gives 1.きれいな本を読みましょう; worst per-key time 0.14 s.
- Activation of `jpn-jpan` (329,451 codes) was measured at 11.3 s at first and 3.6 s after the speed work below.

## Approach

Memory consulted: none (no memory.md)

- `scripts/jmdict-to-tsv.el` converts the unpacked JMdict XML to the project TSV format; `Taskfile.yml` has the task `dictionary-jmdict`.
- The generated file is separate from `dictionaries/jpn-jpan.tsv`; the loader reads it as a fallback so hand edits always win.
- Speed work:
  - `ffime-dictionary-add` got an optional WITHOUT-PREFIXES argument (hash index only, no trie node). Generated forms use it, so conjugated forms are found by exact code and by segmentation but no longer appear as completions of a longer input.
  - `ffime-dictionary-common-prefixes` uses hash lookups bounded by a new dictionary slot `max-units`.
  - `ffime-trie.el` nodes keep children in an alist up to 8 and in a hash table beyond (no big gain measured by itself).
  - Derived forms (forms of 食べられる, 食べたい ...) are generated only for words with frequency >= 500 (`ffime-conjugation-derived-minimum-frequency`). A derived verb gets only polite, negative, past, te, polite-past, polite-negative, polite-negative-past, negative-past (`ffime-conjugation--derived-verb-forms`); potential/passive duplicates are derived once. `ffime-conjugation-forms` got an optional ONLY argument.
- Known weakness from the source's frequency data: kinou gives 機能 (nf01, 1000) above 昨日 (865). The user can add a row to `jpn-jpan.tsv` (it wins) and learned picks re-rank.

## Affected Areas

- `scripts/jmdict-to-tsv.el` (new)
- `dictionaries/jpn-jpan-jmdict.tsv` (new, generated)
- `dictionaries/jpn-jpan.tsv` (header comment)
- `Taskfile.yml`
- `ffime-dictionary.el`
- `ffime-trie.el`
- `methods/ffime-method-jpn-jpan.el`
- `engines/ffime-engine-conjugation.el`
- `tests/ffime-jmdict-test.el` (new)
- `tests/ffime-conjugation-test.el`

## Out of Scope

- Ranking by context: ranking is JMdict's newspaper frequency only.
- Word-level transcription.
- Checking of the pos choices and the rows by a native speaker: they are JMdict's data and the conversion's.
- Derived forms for words below frequency 500.
- Downloading at run time and unpacking the .gz (no `gunzip` handling: the input must be unpacked).
- Windows: the converter and the task are untested on Windows.
- A hand test (`task try`, `C-\` `jpn-jpan`, wait about 4 s the first time, type kyouhatenkigaiidesune, expect 今日は天気がいいですね).

## Implementation Notes

Done in one slice on `main`; nothing is committed.

Tests: `tests/ffime-jmdict-test.el` (new, 12 tests: converter rows from inline XML samples, kana-only, katakana reading, suru nouns, adjective classes, rejected class dropped, entity decoding, fallback file with main winning, entries without prefixes, trie node with many children) plus the changed test `ffime-conjugation-ii-good` in `tests/ffime-conjugation-test.el`: the old test expected an error for いい/良い with adj-ii, the new behaviour accepts it.

Unverified: not tried by hand in an interactive Emacs; Windows; correctness of the pos and ranking data from a native speaker's view.

## Validation

- Before the slice: 162 tests. After: `task test` printed `Ran 174 tests, 174 results as expected, 0 unexpected`; 0 skipped.
- `task compile-check`: no warnings.
- `task dictionary-jmdict` was run and reproduced the file on disk byte for byte (`cmp`).

## Documentation Review

No README or CHANGELOG exists in the repo.
CI review: not applicable (no CI, build or release files in the repo)

Finding for the user's approval, NOT applied (constitution file): the line in `specs/tech-stack.md` about `dictionaries/<id>.tsv` does not mention the generated `jpn-jpan-jmdict.tsv`, the fallback-file mechanism or the CC BY-SA 4.0 obligation of the generated file. Committing the generated file is the user's decision.

## Documentation Updates

None. `specs/tech-stack.md` was not edited; the finding above awaits the user's approval.
