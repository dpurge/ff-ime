;;; ffime-wubi-test.el --- Wubi, dictionary cache, top-up  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defconst ffime-wubi-test--file
  (expand-file-name "../dictionaries/cmn-hans-wubi.tsv"
                    (file-name-directory (or load-file-name buffer-file-name))))

(defun ffime-wubi-test--type (composer keys)
  "Type KEYS into COMPOSER; return (COMMITTED PREEDIT STATUS)."
  (let ((out ""))
    (seq-doseq (key keys)
      (setq out (concat out (ffime-compose-key composer key))))
    (list out (ffime-compose-preedit composer) (ffime-compose-status composer))))

(defun ffime-wubi-test--small (&rest rows)
  "Return a top-up composer on a dictionary of ROWS, each (CODE PHRASE)."
  (let ((dictionary (make-ffime-dictionary :separator "")))
    (dolist (row rows)
      (ffime-dictionary-add dictionary (make-ffime-entry :code (car row) :phrase (cadr row))))
    (make-ffime-conversion-composer
     :parser #'ffime-conversion-parse-characters
     :converter (make-ffime-dictionary-converter :dictionary dictionary)
     :key-chars "abcdefghijklmnopqrstuvwxyz" :separator "" :top-up t)))

;;; The top-up option, on its own

(ert-deftest ffime-top-up-commits-first-candidate-when-no-code-continues ()
  (let ((composer (ffime-wubi-test--small '("ab" "X") '("abc" "Y") '("d" "Z"))))
    (should (equal (ffime-wubi-test--type composer "abc") '("" "abc" "1.Y")))
    ;; "abcd" continues nothing: Y is committed and d starts the next code
    (should (equal (ffime-wubi-test--type composer "d") '("Y" "d" "1.Z")))))

(ert-deftest ffime-top-up-is-off-by-default ()
  (let ((composer (ffime-wubi-test--small '("ab" "X"))))
    (setf (ffime-conversion-composer-top-up composer) nil)
    (should (equal (ffime-wubi-test--type composer "abc") '("" "abc" "")))))

(ert-deftest ffime-top-up-needs-candidates-before ()
  ;; nothing typed matches yet: the key is just appended
  (let ((composer (ffime-wubi-test--small '("ab" "X"))))
    (should (equal (ffime-wubi-test--type composer "zq") '("" "zq" "")))))

;;; Dictionary cache

(ert-deftest ffime-dictionary-cache-reloads-only-when-the-file-changes ()
  (let ((file (make-temp-file "ffime" nil ".tsv" "a\tX\n")))
    (unwind-protect
        (let ((first (ffime-dictionary-load-tsv-cached file :separator "")))
          (should (eq first (ffime-dictionary-load-tsv-cached file :separator "")))
          (should-not (eq first (ffime-dictionary-load-tsv-cached file :separator " ")))
          (sleep-for 1.1)
          (with-temp-file file (insert "a\tX\nb\tY\n"))
          (let ((second (ffime-dictionary-load-tsv-cached file :separator "")))
            (should-not (eq first second))
            (should (ffime-dictionary-exact second '("b")))))
      (delete-file file))))

;;; The converted table

(ert-deftest ffime-wubi-table-keeps-the-original-order ()
  (let ((dictionary (ffime-dictionary-load-tsv-cached ffime-wubi-test--file :separator "")))
    (should (equal (mapcar #'ffime-entry-phrase
                           (ffime-dictionary-exact dictionary '("a" "f" "c" "n")))
                   '("靶" "鞍马" "𦿋" "𩍑" "𣰛")))
    (should (equal (ffime-entry-phrase
                    (car (ffime-dictionary-exact dictionary '("a" "f" "c" "k"))))
                   "靶台"))))

(ert-deftest ffime-wubi-composer-picks-and-tops-up ()
  (let ((make (lambda () (ffime-wubi-make-composer ffime-wubi-test--file 'cmn))))
    (should (equal (ffime-wubi-test--type (funcall make) "afcn")
                   '("" "afcn" "1.靶 2.鞍马 3.𦿋 4.𩍑 5.𣰛")))
    (should (equal (car (ffime-wubi-test--type (funcall make) "afcn ")) "靶"))
    (should (equal (car (ffime-wubi-test--type (funcall make) "afcn2")) "鞍马"))
    ;; a fifth letter commits the first candidate of afcn, then q starts again
    (pcase-let ((`(,out ,preedit ,_) (ffime-wubi-test--type (funcall make) "afcnq")))
      (should (equal out "靶"))
      (should (equal preedit "q")))))

(ert-deftest ffime-wubi-ret-commits-the-letters-and-backspace-edits ()
  (let ((composer (ffime-wubi-make-composer ffime-wubi-test--file 'cmn)))
    (ffime-wubi-test--type composer "afc")
    (ffime-compose-backspace composer)
    (should (equal (ffime-compose-preedit composer) "af"))
    (should (equal (ffime-compose-finish composer) "af"))))

(ert-deftest ffime-wubi-method-end-to-end ()
  (with-temp-buffer
    (activate-input-method "cmn-hans-wubi")
    (let ((unread-command-events (listify-key-sequence "fcn2")))
      (should (equal (ffime-input-method ?a) (append "鞍马" nil))))))

(provide 'ffime-wubi-test)
;;; ffime-wubi-test.el ends here
