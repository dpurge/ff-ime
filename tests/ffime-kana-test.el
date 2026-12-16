;;; ffime-kana-test.el --- Romaji, kana conversion, Japanese method  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defconst ffime-kana-test--fixture
  (expand-file-name "fixtures/jpn-fixture.tsv"
                    (file-name-directory (or load-file-name buffer-file-name))))

;;; Romaji -> kana

(defmacro ffime-kana-test--romaji (&rest cases)
  `(progn ,@(mapcar (lambda (case)
                      `(should (equal (ffime-kana-romaji ,(car case)) ',(cdr case))))
                    cases)))

(ert-deftest ffime-kana-basic-rows ()
  (ffime-kana-test--romaji
   ("a" "あ") ("ka" "か") ("shi" "し") ("si" "し") ("chi" "ち") ("ti" "ち")
   ("tsu" "つ") ("tu" "つ") ("fu" "ふ") ("hu" "ふ") ("ji" "じ") ("zi" "じ")
   ("wo" "を") ("ya" "や") ("ro" "ろ") ("zu" "ず") ("du" "づ")))

(ert-deftest ffime-kana-yoon-and-small-kana ()
  (ffime-kana-test--romaji
   ("kya" "きゃ") ("sha" "しゃ") ("sya" "しゃ") ("ja" "じゃ") ("jya" "じゃ")
   ("cha" "ちゃ") ("nya" "にゃ") ("ryo" "りょ") ("she" "しぇ") ("fa" "ふぁ")
   ("xtu" "っ") ("ltsu" "っ") ("xya" "ゃ")))

(ert-deftest ffime-kana-double-consonants ()
  (ffime-kana-test--romaji
   ("kka" "っか") ("matcha" "まっちゃ") ("tchi" "っち") ("sshi" "っし")
   ("kitte" "きって")))

(ert-deftest ffime-kana-n ()
  (ffime-kana-test--romaji
   ("n" "ん") ("nihon" "にほん") ("nihongo" "にほんご") ("kann" "かん")
   ("konnichiha" "こんにちは") ("shin'yo" "しんよ") ("nnn" "んん")
   ("kinyuu" "きにゅう") ("nyu" "にゅ")))

(ert-deftest ffime-kana-punctuation ()
  (ffime-kana-test--romaji
   ("ra-men" "らーめん") ("a,." "あ、。")))

(ert-deftest ffime-kana-pending-romaji ()
  (should (equal (ffime-kana-romaji "k") '("" . "k")))
  (should (equal (ffime-kana-romaji "sh") '("" . "sh")))
  (should (equal (ffime-kana-romaji "nihonk") '("にほん" . "k")))
  (should (equal (ffime-kana-romaji "ny") '("" . "ny")))
  (should (equal (ffime-kana-romaji "tch") '("っ" . "ch"))))

(ert-deftest ffime-kana-unknown-letters-stay ()
  (should (equal (ffime-kana-romaji "qa") '("qあ"))))

(ert-deftest ffime-kana-katakana ()
  (should (equal (ffime-kana-katakana "にほんご") "ニホンゴ"))
  (should (equal (ffime-kana-katakana "きゃっと") "キャット"))
  (should (equal (ffime-kana-katakana "らーめん") "ラーメン")))

;;; Candidates

(defun ffime-kana-test--converter ()
  (make-ffime-kana-converter
   :dictionary (ffime-dictionary-load-tsv ffime-kana-test--fixture
                                          :language 'jpn :separator "")))

(defun ffime-kana-test--candidates (romaji)
  (mapcar #'ffime-candidate-phrase
          (ffime-convert (ffime-kana-test--converter)
                         (car (ffime-kana-parse romaji)))))

(ert-deftest ffime-kana-convert-order ()
  ;; exact, the kana as typed, katakana, then completions
  (should (equal (ffime-kana-test--candidates "nihongo")
                 '("日本語" "にほんご" "ニホンゴ")))
  (should (equal (ffime-kana-test--candidates "nihon")
                 '("日本" "にほん" "ニホン" "日本語" "日本人")))
  (should (equal (ffime-kana-test--candidates "kanji")
                 '("漢字" "感じ" "幹事" "かんじ" "カンジ")))
  (should (equal (ffime-kana-test--candidates "tabe")
                 '("たべ" "タベ" "食べる")))
  (should (equal (ffime-kana-test--candidates "qa") '("qあ" "qア"))))

;;; Composer

(defun ffime-kana-test--composer ()
  (make-ffime-conversion-composer
   :parser #'ffime-kana-parse
   :converter (ffime-kana-test--converter)
   :key-chars "abcdefghijklmnopqrstuvwxyz'-,."
   :separator ""
   :finish-function #'ffime-kana-committed-text))

(defun ffime-kana-test--type (keys)
  (let ((c (ffime-kana-test--composer)) (out ""))
    (seq-doseq (k keys) (setq out (concat out (ffime-compose-key c k))))
    (list out (ffime-compose-preedit c) (ffime-compose-status c))))

(ert-deftest ffime-kana-composer-shows-kana-and-candidates ()
  (should (equal (ffime-kana-test--type "nihongo")
                 '("" "にほんご" "1.日本語 2.にほんご 3.ニホンゴ")))
  (should (equal (ffime-kana-test--type "nihonk") '("" "にほんk" ""))))

(ert-deftest ffime-kana-composer-selects ()
  (should (equal (car (ffime-kana-test--type "nihongo ")) "日本語"))
  (should (equal (car (ffime-kana-test--type "nihongo2")) "にほんご"))
  (should (equal (car (ffime-kana-test--type "nihongo3")) "ニホンゴ"))
  (should (equal (car (ffime-kana-test--type "kanji2")) "感じ")))

(ert-deftest ffime-kana-composer-ret-commits-kana-not-romaji ()
  (let ((c (ffime-kana-test--composer)))
    (seq-doseq (k "nihonk") (ffime-compose-key c k))
    (should (equal (ffime-compose-finish c) "にほんk"))
    (should (equal (ffime-compose-preedit c) ""))))

(ert-deftest ffime-kana-composer-backspace-edits-romaji ()
  (let ((c (ffime-kana-test--composer)))
    (seq-doseq (k "kya") (ffime-compose-key c k))
    (should (equal (ffime-compose-preedit c) "きゃ"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) "ky"))
    (ffime-compose-backspace c)
    (ffime-compose-backspace c)
    (should-not (ffime-compose-backspace c))))

(ert-deftest ffime-kana-composer-punctuation-and-space ()
  (should (equal (ffime-kana-test--type "a,") '("" "あ、" "1.あ、 2.ア、")))  ; "," is a method key
  (should (equal (car (ffime-kana-test--type "5")) "5"))        ; digit, no candidates
  (should (equal (car (ffime-kana-test--type " ")) " ")))

(ert-deftest ffime-jpn-jpan-method-end-to-end ()
  (with-temp-buffer
    (activate-input-method "jpn-jpan")
    (let ((unread-command-events (listify-key-sequence "ihongo ")))
      (should (equal (ffime-input-method ?n) (list ?日 ?本 ?語))))))

(provide 'ffime-kana-test)
;;; ffime-kana-test.el ends here
