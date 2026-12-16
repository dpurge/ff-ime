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

(provide 'ffime-segment-test)
;;; ffime-segment-test.el ends here
