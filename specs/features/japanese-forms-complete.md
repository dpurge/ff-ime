---
title: Complete the Japanese verb and adjective forms, with transcription and grammar words
kind: feature
status: done
version: 1
updated: 2026-12-17
branch: main
---

## Problem / Motivation

The roadmap and specs listed forms that were missing: the negative past (食べなかった, so 本は高くなかった had no chain), the causative-passive, the polite volitional (ましょう), adjective conditionals and transcription of the generated forms. The polite past and negative (ました, ません) were also missing, and derived forms (食べられる, 食べたい) were not conjugated further.

## Acceptance Criteria

- Verb forms are appended after the first eleven (their order is kept): polite-past, polite-negative, polite-negative-past, polite-volitional, negative-past, negative-te, causative-passive and desire, for ichidan, the godan classes, suru and kuru.
- I-adjective forms are appended: conditional (ければ), tara (かったら) and negative-past (くなかった). adj-ii (いい) gets the same forms from よ.
- Potential, passive, causative and causative-passive forms get their own ichidan forms (食べさせられました, 飲めません). The desire form gets adj-i forms (食べたくなかった). One level only.
- A generated form gets a transcription: the stem keeps the dictionary row's transcription and the suffix is generated. Examples: tabemasu, tabeyō, tabemashō, katta, machimasu, benkyō shimasu, ōkikunai, tabetakunai. It is nil when the row has none or does not end in the romaji of the stripped ending.
- The dictionary has the grammar words だ な でした でしょう, so na-adjectives work as plain words followed by な/で/だ words.
- Probe through the `jpn-jpan` composer with the real dictionary: watashihamizuwonomimasendeshita gives 1.私は水を飲みませんでした; tabetakunakatta gives 1.食べたくなかった; tabesaseraremashita gives 1.食べさせられました; honhashizukadeshita gives 1.本は静かでした.

## Approach

Memory consulted: none (no memory.md)

- `engines/ffime-engine-conjugation.el`: new forms are appended to the existing form tables, so the order of the first eleven verb forms is unchanged.
- `ffime-conjugation--derived-classes` and `ffime-conjugation--derived-forms`: potential, passive, causative and causative-passive forms get their own ichidan forms, and desire gets adj-i forms; one level only.
- Transcription: `ffime-conjugation--romaji` converts kana to Hepburn (small ゃゅょ, っ doubling, おう becomes ō). `ffime-conjugation--transcription` keeps the stem's transcription from the dictionary row and generates the suffix.
- `dictionaries/jpn-jpan.tsv`: 16 rows added: だ な でした でしょう へ から まで より ね よ, いる (verb-ichidan), ある (verb-godan-ru), and four na-adjectives きれい しずか (静か) げんき (元気) ゆうめい (有名) marked `pos=adj-na` (informational, no forms). The header comment is updated.
- `tests/fixtures/jpn-fixture.tsv` got しずか だ な でした いる.

## Affected Areas

- `engines/ffime-engine-conjugation.el`
- `dictionaries/jpn-jpan.tsv`
- `tests/fixtures/jpn-fixture.tsv`
- `tests/ffime-conjugation-test.el`
- `specs/features/japanese-conjugation.md` (Out of Scope lines)
- `specs/roadmap.md` (the `japanese-morphology` line)

## Out of Scope

- Checking the new grammar rows, frequencies, nuance of the forms and the transcriptions with a native speaker. For example the godan causative-passive is 飲ませられる; the short form 飲まされる is not generated.
- A hand test (`task try`, `C-\` `jpn-jpan`, type watashihamizuwonomimasendeshita, expect 私は水を飲みませんでした).
- A larger dictionary: words like 読む are not in the small dictionary (probe: kireinahonwoyomimashou gave よ見ましょう). Dictionary size is a separate decision.
- Forms of na-adjectives (they stay plain words).

## Implementation Notes

Done in one slice on `main`; nothing is committed.

Tests in `tests/ffime-conjugation-test.el`:

- Updated: `ffime-conjugation-other-verb-forms` and `ffime-conjugation-godan-tsu-nu-bu-ru` now take the first forms; `ffime-conjugation-adjective-sentence` now expects 本は高くなかった as a chain (it was documented as no chain).
- New: `ffime-conjugation-polite-negative-and-desire-forms`, `ffime-conjugation-i-adjective-conditional-and-negative-past`, `ffime-conjugation-generated-forms-get-a-transcription`, `ffime-conjugation-sentences-with-the-new-forms`, `ffime-conjugation-derived-forms-conjugate-again`.

Dictionary load takes 0.02 s.

Unverified: the new grammar rows, the frequencies, the nuance of the forms and the transcriptions are the assistant's and are unchecked by a native speaker. Not tried by hand in an interactive Emacs.

## Validation

- Before the slice: 153 tests. After: `task test` printed `Ran 158 tests, 158 results as expected, 0 unexpected`; 0 skipped.
- `task compile-check`: no warnings.
- Call sites: `ffime-conjugation--derived-forms` and `ffime-conjugation--transcription` are used inside `ffime-conjugation-expand` and `ffime-conjugation-forms` (same file).

## Documentation Review

No README, CHANGELOG or CI files exist in the repo. Constitution files are unchanged except the `japanese-morphology` line in `specs/roadmap.md`.
CI review: not applicable (no CI, build or release files in the repo)

## Documentation Updates

- `specs/features/japanese-conjugation.md`: the Out of Scope lines for causative-passive, polite volitional, adjective conditionals, the past of the negative and the transcription now say they are built in this spec.
- `specs/roadmap.md`: the `japanese-morphology` line now says remaining: none of the listed forms; `version` is 6 and `updated` is 2026-12-17.
