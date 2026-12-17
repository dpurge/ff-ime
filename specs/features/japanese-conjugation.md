---
title: Japanese verb and adjective conjugation
kind: feature
status: done
version: 3
updated: 2026-12-16
---

## Problem / Motivation

After slice 1 (`specs/features/japanese-segmentation.md`) a sentence is cut into dictionary words, but only the dictionary form of a verb is a word, so a sentence with 飲みます or 食べた finds no chain. This is slice 2 of the roadmap item `japanese-morphology`: make the common verb forms known to the dictionary. Slice 3 (same spec, version 2) does the same for i-adjectives, so 大きかった is a word too. Slice 4 (version 3) adds the remaining verb forms and the irregular adjective いい.

## Acceptance Criteria

- A verb is marked in the dictionary's metadata column with its class: `pos=verb-ichidan`, `pos=verb-godan-u`, `-ku`, `-gu`, `-su`, `-tsu`, `-nu`, `-bu`, `-mu`, `-ru`, `pos=verb-godan-iku` (te form いって, not いいて), `pos=verb-suru`, `pos=verb-kuru`.
- Eleven forms are generated for every marked verb, in this order: polite, negative, past, te, potential, passive, causative, volitional, conditional (the ば form), tara (the たら form) and imperative. Examples of the first four: 食べる gives 食べます, 食べない, 食べた, 食べて; 飲む gives 飲みます, 飲まない, 飲んだ, 飲んで; 来る gives 来ます (reading きます), 来ない (こない), 来た (きた), 来て (きて).
- Examples of the other seven (potential, passive, causative, volitional, conditional, tara, imperative): 食べる gives 食べられる, 食べられる, 食べさせる, 食べよう, 食べれば, 食べたら, 食べろ; 飲む gives 飲める, 飲まれる, 飲ませる, 飲もう, 飲めば, 飲んだら, 飲め; 来る gives 来られる, 来られる, 来させる, 来よう, 来れば, 来たら, 来い; する gives できる, される, させる, しよう, すれば, したら, しろ. Potential and passive are two separate entries; for ichidan verbs and 来る they have the same text, so the dictionary holds both.
- Forms are generated when the dictionary loads, as ordinary dictionary entries (`ffime-conjugation-expand`, passed as the new `:expand` keyword of `ffime-dictionary-load-tsv` and `ffime-dictionary-load-tsv-cached`). Lookup and segmentation have no grammar knowledge and do no analysis at conversion time.
- A wrong class (the reading does not end in the kana the class expects) raises an error that names the verb, its reading, the class and the expected ending.
- A generated entry has no transcription, takes the base verb's frequency, has the annotation `<verb>: <form>` (for example `食べる: polite`) and the metadata `pos=verb-form`, `form=<form>`, `base=<verb>`.
- An i-adjective is marked `pos=adj-i` and gets four forms: negative, past, te and adverb. Example: 大きい gives 大きくない, 大きかった, 大きくて, 大きく. The same rules apply as for verbs (generated at load time, no transcription, base frequency, annotation `<adjective>: <form>`, metadata `pos=verb-form`, `form`, `base`), and a reading that does not end in い raises the same kind of error.
- `pos=adj-ii` is for the kana row いい only: its forms are よくない, よかった, よくて, よく (the stem is よ). The kanji spelling 良い is a row of its own, `pos=adj-i` (reading よい, giving 良くない and so on). A phrase that does not end in いい on an `adj-ii` row (for example 良い) raises an error.
- The method `jpn-jpan` loads its dictionary with `:expand #'ffime-conjugation-expand`; typing `watashihamizuwonomimasu` gives 水を飲みます.

## Approach

Memory consulted: none — no memory.md exists yet

`engines/ffime-engine-conjugation.el` holds one rule per class: how many kana and characters to strip from the reading and the phrase, the expected ending, and the four suffix pairs (reading suffix, phrase suffix). Godan classes come from a table (class, ending, i-row, a-row, e-row, o-row, te, ta) from which the eleven suffixes are built; ichidan, する and 来る have their own rules, and 来る is the only one whose reading and phrase suffixes differ (きます/こない/くれば/こい in the reading, the kanji stays). する has the potential できる and the passive される. `ffime-conjugation-forms` returns the form entries of one verb entry, or nil when it is not marked as a verb. `ffime-conjugation-expand` collects all marked verbs of a dictionary first and then adds their forms, so the dictionary is not changed while it is walked.

I-adjectives are one more rule of the same table (class `adj-i`: strip the final い, add くない, かった, くて or く) with their own form names (`ffime-conjugation--adjective-forms`); polite forms are not generated for them because です is a word of its own and the segmenter cuts 大きいです.

`adj-ii` is a fifth rule: strip the final two kana いい and add よくない, よかった, よくて or よく.

The class is always marked explicitly in the dictionary; it is never guessed. That is the only way to tell an ichidan verb ending in る from a godan-ru verb.

User decisions of 2026-12-16: forms are dictionary, polite, negative, past and te; the class is marked in the metadata column; forms are generated as ordinary dictionary entries when the dictionary loads. On 2026-12-16 the user also asked for いい/よい and for the potential, passive, causative, volitional, conditional and imperative forms.

Design choices of the assistant, not user decisions: both conditionals are generated (ば and たら, as two forms); いい gets its own class `adj-ii` and 良い is a plain `adj-i` row; potential and passive stay separate entries even when their text is equal.

## Affected Areas

- `engines/ffime-engine-conjugation.el`
- `ffime-dictionary.el` (keyword `:expand` of `ffime-dictionary-load-tsv` and `ffime-dictionary-load-tsv-cached`; it is part of the cache key)
- `methods/ffime-method-jpn-jpan.el`
- `dictionaries/jpn-jpan.tsv` (`pos=` classes on the verbs and adjectives, new rows する, four i-adjectives, いい and よい, header comment lines describing the classes)
- `tests/fixtures/jpn-fixture.tsv`
- `tests/ffime-conjugation-test.el`
- `specs/features/japanese-segmentation.md`, `specs/features/japanese-kana-conversion.md` (entry counts and test totals)

## Out of Scope

- Causative-passive (食べさせられる), the polite volitional (食べましょう), conditional forms of adjectives and the past of the negative (たかくなかった, 食べなかった: なかった is not a word and no chain is found). All four are built in `specs/features/japanese-forms-complete.md`.
- Forms for na-adjectives: they are plain words, a noun-like word followed by な/で/だ words.
- Transcription for the generated forms (built in `specs/features/japanese-forms-complete.md`).
- Guessing the verb class: an ichidan verb ending in る and a godan-ru verb are told apart only by the explicit mark.
- Sentence editing, several chains, partial cover (as in slice 1).

## Implementation Notes

- Files: `engines/ffime-engine-conjugation.el`, `:expand` in `ffime-dictionary.el`, `methods/ffime-method-jpn-jpan.el`, `tests/ffime-conjugation-test.el`; verbs in `dictionaries/jpn-jpan.tsv` carry `pos=` classes (食べる, 見る ichidan; 飲む godan-mu; 行く godan-iku; 来る kuru; する suru).
- `tests/ffime-conjugation-test.el` has 12 tests: 7 for slice 2, 2 for slice 3 and 3 for slice 4 (`ffime-conjugation-other-verb-forms`: the seven new forms of ichidan, mu, u, iku, gu, su, 来る and する; `ffime-conjugation-godan-tsu-nu-bu-ru`; `ffime-conjugation-ii-good`: いい and 良い and the error for 良い on `adj-ii`). The slice 3 tests are (`ffime-conjugation-i-adjective`, `ffime-conjugation-adjective-sentence`: ほんはおおきかった gives 本|は|大きかった, and ほんはたかくなかった gives no chain). The slice 2 tests are: `ffime-conjugation-ichidan`, `ffime-conjugation-godan-classes` (mu, ku, iku, u, su, gu), `ffime-conjugation-irregular` (来る, 勉強する), `ffime-conjugation-wrong-class-is-an-error`, `ffime-conjugation-not-a-verb`, `ffime-conjugation-expand-adds-entries-and-sentences-segment` (みずをのみます gives 水|を|飲みます) and `ffime-jpn-jpan-method-types-conjugated-forms` (`tabemasu` gives 食べます; `watashihamizuwonomimasu` gives 私は水を飲みます).
- The godan classes tsu, nu, bu and ru are tested since slice 4 (`ffime-conjugation-godan-tsu-nu-bu-ru`: all forms for 待つ, selected forms for 死ぬ, 遊ぶ, 帰る).
- The dictionary and the fixture each have 46 data lines (44 plus いい `pos=adj-ii` and 良い `pos=adj-i`, 40 before the adjectives 大きい, 小さい, 新しい, 高い); the dictionary has six comment lines more than the fixture: five describing the `pos=` classes and one before the grammar rows (checked with `diff`).
- Unverified: the user has not tried it by hand. Command: `task try`, then `C-\` `jpn-jpan`, type `watashihamizuwonomimasu` and expect 私は水を飲みます as candidate 1.
- Unverified: the test `ffime-jpn-jpan-method-types-conjugated-forms` reads the real `dictionaries/jpn-jpan.tsv`, not the fixture, so a user edit of the words it uses (食べる, 水, 飲む, 私, は, を) can break it.
- Unverified: the user has not tried the adjective forms by hand either (they skipped manual testing). Command: `task try`, then `C-\` `jpn-jpan`, type `honhaookikatta` and expect 本は大きかった.
- Unverified: the user has not tried the slice 4 forms by hand. The nuances of the conditionals (ば against たら) and of the passive, causative and imperative forms are for review by a native speaker.
- Unverified: the sample verb and adjective classes and frequencies are the assistant's and have not been checked by a native speaker.

## Validation

- `task test`: `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:26:41+0100, 5.439628 sec)`; the count was 124 before slice 2 (7 new tests), 131 before slice 3 (2 new tests) and 133 before slice 4 (3 new tests).
- Coverage gap: no by-hand check; no test of the error for a wrong `adj-i` ending; the forms of 死ぬ, 遊ぶ and 帰る are tested only in part.
- Re-run on 2026-12-16 when the status was set: `task test` printed `Ran 144 tests, 144 results as expected, 0 unexpected (2026-12-16 14:44:02+0100, 6.357099 sec)`; `task compile-check` printed no warnings and left no `.elc` files.
- Not verified: typing in a live Emacs by hand (the user deferred it; the only hand tests are those recorded in Implementation Notes), Windows-specific branches, and checks by native speakers; the open items of this spec are listed in its Implementation Notes and Out of Scope.
- Status was set to `done` at the user's request on 2026-12-16, before further hand testing; the separate validating and documenting steps were skipped.

## Documentation Review

Checked on 2026-12-16: the test counts, file names, ids and cross-references of this spec against the code and the other specs (a consistency pass), and the spec itself with `validate-specs`. No other documentation was reviewed for this feature.
The header comment lines of `dictionaries/jpn-jpan.tsv` were read and describe the `pos=` classes and the adjective classes as implemented.
CI review: not applicable (ff-ime has no `.github/workflows` or other CI configuration, and no release process).

## Documentation Updates

Done so far: entry counts (dictionary and fixture have 46 data lines) and test totals (144) in `specs/features/japanese-segmentation.md`, `specs/features/japanese-kana-conversion.md` and the other specs that cite the total. `specs/roadmap.md` (now version 5; the `japanese-morphology` line was last changed in version 4, approved by the user on 2026-12-16): the `japanese-morphology` line lists the remaining work and the done slices. The method, dictionary and file names `jpn-japn` were renamed to `jpn-jpan` on 2026-12-16 (see `specs/features/japanese-kana-conversion.md`).
