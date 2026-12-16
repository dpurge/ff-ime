---
version: 1
status: approved
updated: 2026-12-16
---

## Problem

Emacs Quail handles flat transliteration tables well, but it cannot express
input methods that need state or lookup: Hangul and Devanagari composition,
Microsoft Shuangpin with dictionary conversion, and Japanese kana-to-kanji
conversion. The Korean and Devanagari Quail methods written so far are large
and hard to modify, and there is no Shuangpin or Japanese method outside
third-party packages.

## Users

One person who writes and edits multilingual PhraseForge material in Emacs and
who modifies the input methods themself. Other developers are not a target.

## Value proposition

A small Emacs Lisp input-method framework in which each concern — key loop,
preedit display, script composition, pinyin parsing, dictionary lookup — is a
separate module that can be read and tested on its own, so a new input method
is a short, understandable addition. Sample data of 10–20 entries per language
proves the machinery and is extended by hand over time.

Existing Quail methods stay on Quail. The framework is used only where Quail
is not enough.

## Non-goals

- Replacing or migrating the existing flat-table Quail input methods.
- Exhaustive dictionaries or full linguistic coverage; data starts as samples.
- A mandatory SQLite or external IME engine dependency.
- One universal conversion algorithm; each language engine does its own work.
- A full hieroglyphic layout editor.
