;;; ffime-punctuation-test.el --- Chinese punctuation  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defconst ffime-punct-test--tests
  (file-name-directory (or load-file-name buffer-file-name)))

(defconst ffime-punct-test--punctuation
  (expand-file-name "fixtures/cmn-punctuation-fixture.tsv" ffime-punct-test--tests))

(defun ffime-punct-test--shuangpin ()
  (let ((scheme (ffime-shuangpin-microsoft
                 (expand-file-name "../dictionaries/pinyin-syllables.txt"
                                   ffime-punct-test--tests))))
    (make-ffime-conversion-composer
     :parser (lambda (keys) (ffime-shuangpin-parse scheme keys))
     :converter (make-ffime-dictionary-converter
                 :dictionary (ffime-dictionary-load-tsv
                              (expand-file-name "fixtures/cmn-fixture.tsv"
                                                ffime-punct-test--tests)
                              :language 'cmn))
     :punctuation (ffime-dictionary-load-tsv ffime-punct-test--punctuation :separator "")
     :key-chars "abcdefghijklmnopqrstuvwxyz;")))

(defun ffime-punct-test--wubi ()
  (ffime-wubi-make-composer
   (expand-file-name "../dictionaries/cmn-hans-wubi.tsv" ffime-punct-test--tests)
   'cmn ffime-punct-test--punctuation))

(defun ffime-punct-test--type (composer keys)
  "Type KEYS; return (COMMITTED PREEDIT STATUS)."
  (let ((out ""))
    (seq-doseq (key keys) (setq out (concat out (ffime-compose-key composer key))))
    (list out (ffime-compose-preedit composer) (ffime-compose-status composer))))

;;; One entry: inserted at once

(ert-deftest ffime-punct-single-entry-shuangpin ()
  (should (equal (car (ffime-punct-test--type (ffime-punct-test--shuangpin) ","))  "，"))
  (should (equal (car (ffime-punct-test--type (ffime-punct-test--shuangpin) "nihk,")) "你好，"))
  (should (equal (car (ffime-punct-test--type (ffime-punct-test--shuangpin) "?!")) "？！"))
  (should (equal (car (ffime-punct-test--type (ffime-punct-test--shuangpin) "()")) "（）"))
  ;; ; is also the key of ing, but after a finished syllable it cannot be one
  (should (equal (car (ffime-punct-test--type (ffime-punct-test--shuangpin) "ni;")) "你；"))
  (should (equal (car (ffime-punct-test--type (ffime-punct-test--shuangpin) ";")) "；")))

(ert-deftest ffime-punct-single-entry-wubi ()
  (should (equal (car (ffime-punct-test--type (ffime-punct-test--wubi) ",")) "，"))
  (should (equal (car (ffime-punct-test--type (ffime-punct-test--wubi) "afcn,")) "靶，"))
  (should (equal (car (ffime-punct-test--type (ffime-punct-test--wubi) ":;")) "：；")))

(ert-deftest ffime-punct-without-table-is-literal ()
  (let ((composer (ffime-punct-test--wubi)))
    (setf (ffime-conversion-composer-punctuation composer) nil)
    (should (equal (car (ffime-punct-test--type composer ",")) ","))))

;;; Several entries: candidates, picked by the next key

(ert-deftest ffime-punct-several-entries-wait-for-a-pick ()
  (dolist (make (list #'ffime-punct-test--shuangpin #'ffime-punct-test--wubi))
    (pcase-let ((`(,out ,preedit ,status) (ffime-punct-test--type (funcall make) ".")))
      (should (equal out ""))
      (should (equal preedit "."))
      (should (equal status "1.。 2..")))
    (should (equal (car (ffime-punct-test--type (funcall make) ". ")) "。"))
    (should (equal (car (ffime-punct-test--type (funcall make) ".2")) "."))
    (should (equal (car (ffime-punct-test--type (funcall make) "\"")) ""))
    (should (equal (car (ffime-punct-test--type (funcall make) "\"2")) "”"))
    (should (equal (car (ffime-punct-test--type (funcall make) "[3")) "〖"))))

(ert-deftest ffime-punct-any-other-key-takes-the-first-and-goes-on ()
  (dolist (make (list #'ffime-punct-test--shuangpin #'ffime-punct-test--wubi))
    (should (equal (car (ffime-punct-test--type (funcall make) ".,")) "。，"))
    (should (equal (car (ffime-punct-test--type (funcall make) "..")) "。"))   ; second . pending
    (should (equal (ffime-punct-test--type (funcall make) ".1")
                   '("。" "" "")))))

(ert-deftest ffime-punct-after-letters-commits-them-first ()
  (pcase-let ((`(,out ,preedit ,status) (ffime-punct-test--type (ffime-punct-test--wubi) "afcn.")))
    (should (equal out "靶"))
    (should (equal preedit "."))
    (should (equal status "1.。 2.."))))

(ert-deftest ffime-punct-backspace-finish-and-paging ()
  (let ((composer (ffime-punct-test--wubi)))
    (ffime-punct-test--type composer ".")
    (should (ffime-compose-backspace composer))
    (should (equal (ffime-compose-preedit composer) ""))
    (should (equal (ffime-compose-status composer) "")))
  (let ((composer (ffime-punct-test--wubi)))
    (ffime-punct-test--type composer "[")
    (should (equal (ffime-compose-finish composer) "["))      ; RET takes the first
    (should (equal (ffime-compose-preedit composer) "")))
  (let ((composer (ffime-punct-test--wubi)))
    (ffime-punct-test--type composer "[")
    (should-not (ffime-compose-page composer 'next))          ; one page: no paging
    (should (equal (ffime-compose-preedit composer) "["))))

(ert-deftest ffime-punct-methods-use-the-real-table ()
  (with-temp-buffer
    (activate-input-method "cmn-hans")
    (let ((unread-command-events (listify-key-sequence "")))
      (should (equal (ffime-input-method ?,) (list ?，)))))
  (with-temp-buffer
    (activate-input-method "cmn-hans-wubi")
    (let ((unread-command-events nil))
      (should (equal (ffime-input-method ?,) (list ?，))))))

(provide 'ffime-punctuation-test)
;;; ffime-punctuation-test.el ends here
