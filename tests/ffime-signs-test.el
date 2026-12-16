;;; ffime-signs-test.el --- Sign methods  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defconst ffime-signs-test--tests
  (file-name-directory (or load-file-name buffer-file-name)))

(defconst ffime-signs-test--egy-file
  (expand-file-name "../dictionaries/egy-egyp.tsv" ffime-signs-test--tests))

(defconst ffime-signs-test--sux-file
  (expand-file-name "fixtures/sux-fixture.tsv" ffime-signs-test--tests))

(defun ffime-signs-test--phrase (file code)
  "Return the phrase of the first entry with CODE in the dictionary FILE."
  (ffime-entry-phrase
   (car (ffime-dictionary-exact (ffime-dictionary-load-tsv file :separator "")
                                (mapcar #'string code)))))

(defun ffime-signs-test--type (file keys)
  "Type KEYS into a composer on FILE; return (COMMITTED PREEDIT STATUS)."
  (let ((composer (ffime-signs-make-composer file 'test)) (out ""))
    (seq-doseq (key keys)
      (setq out (concat out (ffime-compose-key composer key))))
    (list out (ffime-compose-preedit composer) (ffime-compose-status composer))))

;;; Egyptian: Gardiner codes from Unicode names

(ert-deftest ffime-egy-dictionary-matches-unicode ()
  (let ((dictionary (ffime-dictionary-load-tsv ffime-signs-test--egy-file :separator "")))
    (should (equal (ffime-signs-test--phrase ffime-signs-test--egy-file "a1")
                   (string #x13000)))
    (should (equal (ffime-entry-annotation
                    (car (ffime-dictionary-exact dictionary (mapcar #'string "aa1"))))
                   "Aa1"))
    (should (= 1072 (hash-table-count (ffime-dictionary-index dictionary))))))

(ert-deftest ffime-egy-code-is-case-folded-and-shows-label ()
  (pcase-let ((`(,out ,preedit ,status)
               (ffime-signs-test--type ffime-signs-test--egy-file "A1")))
    (should (equal out ""))
    (should (equal preedit "a1"))
    (should (string-prefix-p (concat "1." (string #x13000) " A1 2.") status))))

(ert-deftest ffime-egy-digits-extend-the-code ()
  (pcase-let ((`(,out ,preedit ,status)
               (ffime-signs-test--type ffime-signs-test--egy-file "a10")))
    (should (equal out ""))
    (should (equal preedit "a10"))
    (should (string-prefix-p
             (concat "1." (ffime-signs-test--phrase ffime-signs-test--egy-file "a10") " A10")
             status))))

(ert-deftest ffime-egy-selection ()
  (let ((first (ffime-signs-test--phrase ffime-signs-test--egy-file "a1"))
        (second (ffime-signs-test--phrase ffime-signs-test--egy-file "a10")))
    (should (equal (car (ffime-signs-test--type ffime-signs-test--egy-file "a1 ")) first))
    (should (equal (car (ffime-signs-test--type ffime-signs-test--egy-file "a1!")) first))
    ;; exact match first, then the completions in natural code order
    (should (equal (car (ffime-signs-test--type ffime-signs-test--egy-file "a1@")) second))))

;;; Sumerian: sample dictionary (frozen copy as fixture)

(ert-deftest ffime-sux-several-codes-one-sign ()
  (should (equal (ffime-signs-test--phrase ffime-signs-test--sux-file "an")
                 (ffime-signs-test--phrase ffime-signs-test--sux-file "dijir")))
  (should (equal (ffime-signs-test--phrase ffime-signs-test--sux-file "a")
                 (string #x12000))))

(ert-deftest ffime-sux-exact-then-completions-with-sign-names ()
  (pcase-let ((`(,_ ,preedit ,status)
               (ffime-signs-test--type ffime-signs-test--sux-file "a")))
    (should (equal preedit "a"))
    (should (string-prefix-p (concat "1." (string #x12000) " A 2.") status))))

(ert-deftest ffime-sux-digit-in-reading ()
  (should (equal (car (ffime-signs-test--type ffime-signs-test--sux-file "e2 "))
                 (string (char-from-name "CUNEIFORM SIGN E2")))))

(ert-deftest ffime-sux-unknown-code-commits-the-letters ()
  (should (equal (car (ffime-signs-test--type ffime-signs-test--sux-file "zzz "))
                 "zzz ")))

;;; Output is a string: a phrase may be several signs, metadata survives

(ert-deftest ffime-signs-multi-sign-phrase-and-metadata ()
  (let* ((coding-system-for-write 'utf-8)
         (file (make-temp-file "ffime" nil ".tsv"
                               (concat "dingirgal\t" (string #x1202D #x122D6)
                                       "\t\t0\tgreat god\tsign-name=AN.GAL\n")))
         (composer (ffime-signs-make-composer file 'sux)))
    (unwind-protect
        (progn
          (seq-doseq (key "dingirgal") (ffime-compose-key composer key))
          (should (equal (ffime-compose-key composer ?\s)
                         (string #x1202D #x122D6)))
          (should (equal (ffime-entry-metadata
                          (car (ffime-dictionary-exact
                                (ffime-dictionary-load-tsv file :separator "")
                                (mapcar #'string "dingirgal"))))
                         '(:sign-name "AN.GAL"))))
      (delete-file file))))

(ert-deftest ffime-signs-methods-run-end-to-end ()
  (with-temp-buffer
    (activate-input-method "egy-egyp")
    (let ((unread-command-events (listify-key-sequence "1 ")))
      (should (equal (ffime-input-method ?a)
                     (list #x13000)))))
  (with-temp-buffer
    (activate-input-method "sux-xsux")
    (let ((unread-command-events (listify-key-sequence "n ")))
      (should (equal (ffime-input-method ?a)
                     (list (char-from-name "CUNEIFORM SIGN AN")))))))

(provide 'ffime-signs-test)
;;; ffime-signs-test.el ends here
