;;; ffime-jmdict-test.el --- JMdict converter, fallback dictionary files  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)
(load (expand-file-name "../scripts/jmdict-to-tsv.el"
                        (file-name-directory (or load-file-name buffer-file-name)))
      nil t)

(defun ffime-jmdict-test--entry (kanji readings senses)
  "Return JMdict entry text.  KANJI: ((SPELLING PRI...)...), READINGS: ((READING PRI...)...)."
  (concat "<entry>\n"
          (mapconcat (lambda (k)
                       (format "<k_ele>\n<keb>%s</keb>\n%s</k_ele>\n" (car k)
                               (mapconcat (lambda (p) (format "<ke_pri>%s</ke_pri>\n" p))
                                          (cdr k) "")))
                     kanji "")
          (mapconcat (lambda (r)
                       (format "<r_ele>\n<reb>%s</reb>\n%s</r_ele>\n" (car r)
                               (mapconcat (lambda (p) (format "<re_pri>%s</re_pri>\n" p))
                                          (cdr r) "")))
                     readings "")
          (mapconcat (lambda (s)
                       (format "<sense>\n%s<gloss>%s</gloss>\n</sense>\n"
                               (mapconcat (lambda (p) (format "<pos>&%s;</pos>\n" p)) (car s) "")
                               (cdr s)))
                     senses "")
          "</entry>"))

(defun ffime-jmdict-test--rows (&rest args)
  (apply #'ffime-jmdict--entry-rows (list (apply #'ffime-jmdict-test--entry args))))

(ert-deftest ffime-jmdict-verb-row-has-class-frequency-and-gloss ()
  (should (equal (ffime-jmdict-test--rows '(("食べる" "ichi1")) '(("たべる" "ichi1"))
                                          '((("v1" "vt") . "to eat")))
                 '(("たべる" "食べる" "" "300" "to eat" "pos=verb-ichidan")))))

(ert-deftest ffime-jmdict-nf-rank-sets-the-frequency ()
  (should (equal (nth 3 (car (ffime-jmdict-test--rows '(("本" "ichi1" "nf01")) '(("ほん"))
                                                      '((("n") . "book")))))
                 "1000"))
  (should (equal (nth 3 (car (ffime-jmdict-test--rows '(("本" "news2")) '(("ほん"))
                                                      '((("n") . "book")))))
                 "100")))

(ert-deftest ffime-jmdict-rare-spellings-and-untagged-words-are-skipped ()
  ;; 來る is not tagged common, 来る is
  (should (equal (mapcar (lambda (row) (nth 1 row))
                         (ffime-jmdict-test--rows '(("來る") ("来る" "ichi1")) '(("くる" "ichi1"))
                                                  '((("vk") . "to come"))))
                 '("来る")))
  (should-not (ffime-jmdict-test--rows '(("鼠")) '(("ねずみ")) '((("n") . "rat")))))

(ert-deftest ffime-jmdict-word-with-no-common-spelling-is-offered-as-kana ()
  (should (equal (mapcar (lambda (row) (list (nth 0 row) (nth 1 row)))
                         (ffime-jmdict-test--rows '(("嗚呼") ("噫")) '(("ああ" "spec1"))
                                                  '((("int") . "ah"))))
                 '(("ああ" "ああ")))))

(ert-deftest ffime-jmdict-katakana-reading-is-typed-in-hiragana ()
  (should (equal (car (ffime-jmdict-test--rows nil '(("コーヒー" "ichi1"))
                                               '((("n") . "coffee"))))
                 '("こーひー" "コーヒー" "" "300" "coffee" ""))))

(ert-deftest ffime-jmdict-noun-with-suru-also-gets-the-suru-verb ()
  (should (equal (mapcar (lambda (row) (list (nth 0 row) (nth 1 row) (nth 5 row)))
                         (ffime-jmdict-test--rows '(("勉強" "ichi1")) '(("べんきょう" "ichi1"))
                                                  '((("n" "vs") . "study"))))
                 '(("べんきょう" "勉強" "")
                   ("べんきょうする" "勉強する" "pos=verb-suru")))))

(ert-deftest ffime-jmdict-adjective-classes ()
  (should (equal (nth 5 (car (ffime-jmdict-test--rows '(("格好良い" "ichi1")) '(("かっこいい"))
                                                      '((("adj-ix") . "cool")))))
                 "pos=adj-ii"))
  (should (equal (nth 5 (car (ffime-jmdict-test--rows '(("良い" "ichi1")) '(("よい" "ichi1"))
                                                      '((("adj-ix") . "good")))))
                 "pos=adj-i"))
  (should (equal (nth 5 (car (ffime-jmdict-test--rows '(("静か" "ichi1")) '(("しずか" "ichi1"))
                                                      '((("adj-na") . "quiet")))))
                 "pos=adj-na")))

(ert-deftest ffime-jmdict-class-the-conjugator-rejects-is-dropped ()
  ;; marked v5k but the reading ends in ぐ: kept as a plain word, no error
  (should (equal (nth 5 (car (ffime-jmdict-test--rows '(("泳ぐ" "ichi1")) '(("およぐ" "ichi1"))
                                                      '((("v5k") . "to swim")))))
                 "")))

(ert-deftest ffime-jmdict-gloss-entities-are-decoded ()
  (should (equal (nth 4 (car (ffime-jmdict-test--rows nil '(("あ" "ichi1"))
                                                      '((("int") . "Tom &amp; Jerry")))))
                 "Tom & Jerry")))

;;; Fallback files

(defun ffime-jmdict-test--write (name text)
  (let ((file (expand-file-name name temporary-file-directory)))
    (with-temp-file file (insert text))
    file))

(ert-deftest ffime-dictionary-fallback-file-adds-rows-and-the-main-file-wins ()
  (let* ((main (ffime-jmdict-test--write "ffime-main-test.tsv" "きのう\t昨日\t\t1100\tyesterday\n"))
         (extra (ffime-jmdict-test--write
                 "ffime-extra-test.tsv"
                 "きのう\t昨日\t\t865\tother gloss\nきのう\t機能\t\t1000\tfunction\n"))
         (dictionary (ffime-dictionary-load-tsv main :language 'jpn :separator ""
                                                :fallback-files (list extra "/no/such/file.tsv")))
         (entries (ffime-dictionary-exact dictionary '("き" "の" "う"))))
    (unwind-protect
        (progn
          (should (equal (mapcar #'ffime-entry-phrase entries) '("昨日" "機能")))
          (should (equal (ffime-entry-annotation (car entries)) "yesterday")))
      (delete-file main) (delete-file extra))))

(ert-deftest ffime-dictionary-entries-without-prefixes-are-found-exactly-but-not-as-completions ()
  (let ((dictionary (make-ffime-dictionary :separator "")))
    (ffime-dictionary-add dictionary (make-ffime-entry :code "たべ" :phrase "食べ" :frequency 1))
    (ffime-dictionary-add dictionary (make-ffime-entry :code "たべます" :phrase "食べます"
                                                       :frequency 1)
                          t)
    (should (equal (mapcar #'ffime-entry-phrase
                           (ffime-dictionary-exact dictionary '("た" "べ" "ま" "す")))
                   '("食べます")))
    (should (equal (mapcar #'ffime-entry-phrase
                           (ffime-dictionary-prefix dictionary '("た" "べ")))
                   '("食べ")))
    (should (equal (mapcar (lambda (hit) (cons (car hit) (mapcar #'ffime-entry-phrase (cdr hit))))
                           (ffime-dictionary-common-prefixes
                            dictionary '("た" "べ" "ま" "す" "か")))
                   '((2 "食べ") (4 "食べます"))))))

(ert-deftest ffime-trie-node-with-many-children-keeps-them-all ()
  (let ((trie (ffime-trie-create)))
    (dotimes (n 20) (ffime-trie-insert trie (list (format "u%d" n) "x") n))
    (should (equal (ffime-trie-lookup trie '("u0" "x")) '(0)))
    (should (equal (ffime-trie-lookup trie '("u19" "x")) '(19)))
    (should (= 20 (length (ffime-trie-prefix trie nil))))
    (should-not (ffime-trie-lookup trie '("u20" "x")))))

(provide 'ffime-jmdict-test)
;;; ffime-jmdict-test.el ends here
