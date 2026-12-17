---
version: 2
status: approved
updated: 2026-12-17
---

## Languages & runtimes

- Emacs Lisp, `lexical-binding: t`. Developed and tested on GNU Emacs 31.1;
  no older version has been verified.
- Task runner: go-task 3.x.

## Frameworks & libraries

- Emacs core only: `cl-lib` (structs, generics), overlays, keymaps,
  hash tables, `input-method-function`, `register-input-method`.
- No third-party runtime dependency. Quail is not used as a runtime for the
  new engines.

## Infrastructure & tooling

- Tests: ERT, run offline in batch mode with `task test`.
- Warning check: `task compile-check` byte-compiles everything and removes the
  `.elc` files.
- Manual try-out: `task try` starts `emacs -Q` with the methods loaded.
- The project is a git repository; the user commits manually.
- Layout: core modules at the repository root (`ffime-*.el`), one composer or
  parser per file in `engines/`, one declarative method per file in
  `methods/`, sample data in `dictionaries/` (UTF-8 TSV), tests in `tests/`. `quail/` holds
  the flat Quail input methods copied from the user's lang-emacs and renamed to
  `<lang>-<script>` ids; `ffime-quail.el` registers them for `set-input-method`.
  `dictionaries/cmn-hans-wubi.tsv` and `cmn-punctuation.tsv` were converted from a
  GPL-licensed Wubi table; their headers keep the authors' notices.
- `dictionaries/jpn-jpan-jmdict.tsv` is generated from the EDRDG JMdict
  (common words only) by `scripts/jmdict-to-tsv.el`, run with
  `task dictionary-jmdict -- PATH/JMdict_e` on the unpacked XML. JMdict is
  licensed CC BY-SA 4.0: the generated file keeps its attribution header and
  must stay under the same licence. The hand-edited `jpn-jpan.tsv` is the
  main file; the generated file is loaded after it as a fallback
  (`:fallback-files`), and a row with the same code and phrase in the main
  file wins.

## Key conventions

- One concern per module. A composer is pure (keys in, strings out) and is
  testable without a buffer; only the key loop and display modules touch the
  Emacs UI.
- A composer implements the generics in `ffime-composer.el`: key, backspace,
  finish, reset and preedit are required; status, page, script and
  attach-learning have defaults and are optional.
- The preedit is shown with an overlay; the buffer is not modified while
  composing.
- Dictionary data is human-readable TSV that the user extends by hand.
- Code must run on Emacs on macOS and Windows: no POSIX-only calls.
- A language method is identified by its ISO 639-3 language code and ISO 15924
  script code joined by a hyphen, as in the user's PhraseForge data
  (`cmn-hans`, `cmn-hant`, `kor-kore`); a second input scheme for the same language and script takes a suffix (`kor-kore-kbd`, `hin-deva-quail`). That id is the input-method name, the
  method file is `methods/ffime-method-<id>.el` and its dictionary is
  `dictionaries/<id>.tsv`. Scripts of one language share engines and differ
  only in data. Demo methods without a language (`ffime-toy`) keep the
  `ffime-` prefix.
- The candidate list is shown in the echo area, never in the text line.
- Public symbols use the `ffime-` prefix; the public entry file is
  `phraseforge-ime.el`.
- Do not run tests against the user's real Emacs configuration; use `-Q`.
