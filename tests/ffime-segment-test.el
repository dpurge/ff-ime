;;; ffime-segment-test.el --- Sentence segmentation  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defconst ffime-segment-test--fixture
  (expand-file-name "fixtures/jpn-fixture.tsv"
                    (file-name-directory (or load-file-name buffer-file-name))))

(defun ffime-segment-test--dictionary (&rest rows)
  "Dictionary of ROWS (CODE PHRASE FREQUENCY), one unit per character."
  (let ((dictionary (make-ffime-dictionary :separator "")))
    (dolist (row rows dictionary)
      (ffime-dictionary-add dictionary
                            (make-ffime-entry :code (nth 0 row) :phrase (nth 1 row)
                                              :frequency (nth 2 row))))))

(defun ffime-segment-test--phrases (dictionary reading)
  (mapcar #'ffime-entry-phrase (ffime-segment dictionary (ffime-segment-test--units reading))))

(defun ffime-segment-test--units (string)
  (mapcar #'string string))

(ert-deftest ffime-segment-fewest-words-first ()
  (let ((d (ffime-segment-test--dictionary '("ab" "AB" 1) '("a" "A" 100) '("b" "B" 100))))
    (should-not (ffime-segment d '("a" "b")))      ; one word: plain lookup, not segmentation
    (should (equal (ffime-segment-test--phrases d "abab") '("AB" "AB")))))

(ert-deftest ffime-segment-frequency-breaks-ties ()
  (let ((d (ffime-segment-test--dictionary '("ab" "X" 10) '("a" "A" 5) '("b" "B" 5)
                                            '("c" "C" 1) '("bc" "Y" 50))))
    ;; a|bc (2 words, 55) beats ab|c (2 words, 11)
    (should (equal (ffime-segment-test--phrases d "abc") '("A" "Y")))))

(ert-deftest ffime-segment-needs-full-cover ()
  (let ((d (ffime-segment-test--dictionary '("a" "A" 1) '("b" "B" 1))))
    (should-not (ffime-segment d (ffime-segment-test--units "abx")))
    (should (equal (ffime-segment-test--phrases d "ab") '("A" "B")))))

(ert-deftest ffime-kana-sentence-is-a-candidate ()
  (let ((c (make-ffime-conversion-composer
            :parser #'ffime-kana-parse
            :converter (make-ffime-kana-converter
                        :dictionary (ffime-dictionary-load-tsv
                                     ffime-segment-test--fixture
                                     :language 'jpn :separator ""))
            :key-chars "abcdefghijklmnopqrstuvwxyz'-,."
            :separator "")))
    (seq-doseq (k "watashihagakuseidesu") (ffime-compose-key c k))
    (should (equal (ffime-compose-preedit c) "わたしはがくせいです"))
    (should (equal (ffime-compose-status c)
                   "1.私は学生です 2.わたしはがくせいです 3.ワタシハガクセイデス"))
    (should (equal (ffime-compose-key c ?\s) "私は学生です"))))

;;; Several chains, partial cover, one word changed

(defun ffime-segment-test--chains (dictionary reading count &optional allow-unknown)
  (mapcar (lambda (chain) (mapcar #'ffime-entry-phrase chain))
          (ffime-segment-n-best dictionary (ffime-segment-test--units reading)
                                count allow-unknown)))

(ert-deftest ffime-segment-n-best-lists-other-cuts ()
  (let ((d (ffime-segment-test--dictionary '("ab" "X" 1) '("a" "A" 5) '("b" "B" 5))))
    (should (equal (ffime-segment-test--chains d "abab" 3)
                   '(("X" "X") ("X" "A" "B") ("A" "B" "X"))))
    (should (equal (ffime-segment-test--chains d "abab" 1) '(("X" "X"))))
    ;; one word covers the reading: a plain lookup, no cuts offered
    (should-not (ffime-segment-test--chains d "ab" 3))))

(ert-deftest ffime-segment-partial-cover-keeps-unknown-units ()
  (let ((d (ffime-segment-test--dictionary '("a" "A" 1) '("b" "B" 1))))
    (should-not (ffime-segment-test--chains d "axxb" 1))
    (should (equal (ffime-segment-test--chains d "axxb" 1 t) '(("A" "xx" "B"))))
    (should (equal (ffime-segment-test--chains d "abx" 1 t) '(("A" "B" "x"))))
    ;; no real word at all: nothing to offer
    (should-not (ffime-segment-test--chains d "xyz" 1 t))
    ;; fewer unknown units win over fewer words
    (let ((e (ffime-segment-test--dictionary '("ab" "AB" 9) '("b" "B" 1) '("a" "A" 1))))
      (should (equal (ffime-segment-test--chains e "abx" 1 t) '(("AB" "x")))))))

(defun ffime-segment-test--phrases-for (reading)
  "Candidate phrases of the kana converter on the fixture for romaji READING."
  (let ((converter (make-ffime-kana-converter
                    :dictionary (ffime-dictionary-load-tsv
                                 ffime-segment-test--fixture :language 'jpn :separator ""))))
    (mapcar #'ffime-candidate-phrase
            (ffime-convert converter (car (ffime-kana-parse reading))))))

(ert-deftest ffime-kana-sentence-offers-another-word-for-a-slot ()
  (let ((phrases (ffime-segment-test--phrases-for "kanjinokanji")))
    (should (equal (car phrases) "漢字の漢字"))
    (should (member "感じの漢字" phrases))
    (should (member "漢字の幹事" phrases))
    ;; the plain kana stay right after the best sentence
    (should (equal (seq-take (cdr phrases) 2) '("かんじのかんじ" "カンジノカンジ")))))

(ert-deftest ffime-kana-partial-sentence-is-a-candidate ()
  (let ((phrases (ffime-segment-test--phrases-for "watashihanunu")))
    (should (equal (car phrases) "私はぬぬ"))
    (should (member "わたしはぬぬ" phrases))))

(provide 'ffime-segment-test)
;;; ffime-segment-test.el ends here
