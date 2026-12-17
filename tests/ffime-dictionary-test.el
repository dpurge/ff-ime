;;; ffime-dictionary-test.el --- Trie, dictionary, candidates  -*- lexical-binding: t; -*-

(require 'ert)
(require 'ffime-trie)
(require 'ffime-dictionary)
(require 'ffime-candidates)

(defconst ffime-test--tests
  (file-name-directory (or load-file-name buffer-file-name)))

(defconst ffime-test--data
  (expand-file-name "../dictionaries/"
                    (file-name-directory (or load-file-name buffer-file-name))))

;;; Trie

(defun ffime-trie-test--sample ()
  (let ((trie (ffime-trie-create)))
    (ffime-trie-insert trie '("ni") 'ni)
    (ffime-trie-insert trie '("ni" "hao") 'nihao)
    (ffime-trie-insert trie '("ni" "hao") 'nihao2)
    (ffime-trie-insert trie '("nian") 'nian)
    trie))

(ert-deftest ffime-trie-lookup-exact ()
  (let ((trie (ffime-trie-test--sample)))
    (should (equal (ffime-trie-lookup trie '("ni" "hao")) '(nihao nihao2)))
    (should (equal (ffime-trie-lookup trie '("ni")) '(ni)))
    (should-not (ffime-trie-lookup trie '("hao")))))

(ert-deftest ffime-trie-prefix-is-by-unit-not-by-character ()
  (let ((trie (ffime-trie-test--sample)))
    (should (equal (sort (ffime-trie-prefix trie '("ni")) #'string<)
                   '(ni nihao nihao2)))      ; no `nian': it is another unit
    (should (= 2 (length (ffime-trie-prefix trie '("ni") 2))))
    (should-not (ffime-trie-prefix trie '("x")))))

(ert-deftest ffime-trie-common-prefixes ()
  (let ((trie (ffime-trie-create)))
    (dolist (word '("に" "にほん" "にほんご"))
      (ffime-trie-insert trie (mapcar #'string word) word))
    (should (equal (ffime-trie-common-prefixes trie (mapcar #'string "にほんごを"))
                   '((1 "に") (3 "にほん") (4 "にほんご"))))))

;;; Dictionary

(ert-deftest ffime-dictionary-sample-file ()
  (let ((dictionary (ffime-dictionary-load-tsv
                     (expand-file-name "fixtures/cmn-fixture.tsv" ffime-test--tests)
                     :language 'cmn)))
    (should (equal (mapcar #'ffime-entry-phrase
                           (ffime-dictionary-exact dictionary '("ni")))
                   '("你" "泥" "尼")))
    (should (equal (ffime-entry-transcription
                    (car (ffime-dictionary-exact dictionary '("ni" "hao"))))
                   "nǐ hǎo"))
    (should (equal (mapcar #'ffime-entry-phrase
                           (ffime-dictionary-prefix dictionary '("ni" "hao")))
                   '("你好" "你好吗")))))

(ert-deftest ffime-dictionary-char-separator ()
  (let ((dictionary (make-ffime-dictionary :separator "")))
    (dolist (code '("ni" "nihon" "nihongo"))
      (ffime-dictionary-add dictionary (make-ffime-entry :code code :phrase code)))
    (should (equal (mapcar #'car (ffime-dictionary-common-prefixes
                                  dictionary (mapcar #'string "nihongoe")))
                   '(2 5 7)))))

(ert-deftest ffime-dictionary-bad-line-names-file-and-line ()
  (let ((file (make-temp-file "ffime" nil ".tsv" "ok\tOK\nbroken\n")))
    (unwind-protect
        (let ((message (cadr (should-error (ffime-dictionary-load-tsv file)))))
          (should (string-match-p ":2:" message)))
      (delete-file file))))

;;; Metadata column and deterministic order

(ert-deftest ffime-dictionary-metadata-column ()
  (let* ((file (make-temp-file "ffime" nil ".tsv"
                               "a1\tX\t\t0\tA1\tgardiner=A1;sign-name=man\nb\tY\n"))
         (dictionary (ffime-dictionary-load-tsv file :separator "")))
    (unwind-protect
        (progn
          (should (equal (ffime-entry-metadata
                          (car (ffime-dictionary-exact dictionary '("a" "1"))))
                         '(:gardiner "A1" :sign-name "man")))
          (should-not (ffime-entry-metadata
                       (car (ffime-dictionary-exact dictionary '("b"))))))
      (delete-file file))))

(ert-deftest ffime-dictionary-equal-frequency-uses-natural-code-order ()
  (let ((dictionary (make-ffime-dictionary :separator "")))
    (dolist (code '("a10" "a2" "a1" "a21"))
      (ffime-dictionary-add dictionary (make-ffime-entry :code code :phrase code)))
    (should (equal (mapcar #'ffime-entry-phrase
                           (ffime-dictionary-prefix dictionary '("a")))
                   '("a1" "a2" "a10" "a21")))))

;;; Candidates

(ert-deftest ffime-candidates-paging ()
  (let* ((items (mapcar (lambda (n) (make-ffime-candidate :phrase (format "c%d" n) :score n))
                        (number-sequence 1 7)))
         (list (make-ffime-candidate-list :items items :page-size 3)))
    (should (= 3 (ffime-candidate-list-page-count list)))
    (should (equal (ffime-candidate-list-format list) "1.c1 2.c2 3.c3 (1/3; Tab/S-Tab)"))
    (ffime-candidate-list-next-page list)
    (ffime-candidate-list-next-page list)
    (should-not (ffime-candidate-list-next-page list))
    (should (equal (ffime-candidate-list-format list) "1.c7 (3/3; Tab/S-Tab)"))
    (should (equal (ffime-candidate-phrase (ffime-candidate-list-nth-on-page list 1)) "c7"))
    (should-not (ffime-candidate-list-nth-on-page list 2))))

(ert-deftest ffime-candidates-labels-show-annotation-or-code ()
  (let* ((with (make-ffime-entry :code "an" :phrase "X" :annotation "AN"))
         (without (make-ffime-entry :code "ab" :phrase "Y"))
         (list (make-ffime-candidate-list
                :items (ffime-candidates-from-entries (list with without)))))
    (should (equal (ffime-candidate-list-format list) "1.X 2.Y"))
    (should (equal (ffime-candidate-list-format list t) "1.X AN 2.Y ab"))))

(ert-deftest ffime-candidates-rank-and-dedupe ()
  (let ((ranked (ffime-candidates-dedupe
                 (ffime-candidates-rank
                  (list (make-ffime-candidate :phrase "a" :score 1)
                        (make-ffime-candidate :phrase "b" :score 5)
                        (make-ffime-candidate :phrase "a" :score 9))))))
    (should (equal (mapcar #'ffime-candidate-phrase ranked) '("a" "b")))))

(provide 'ffime-dictionary-test)
;;; ffime-dictionary-test.el ends here
