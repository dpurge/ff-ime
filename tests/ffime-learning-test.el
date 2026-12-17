;;; ffime-learning-test.el --- Learned picks  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defmacro ffime-learning-test--with-clean-state (&rest body)
  "Run BODY with an empty temporary learning directory and no loaded tables."
  `(let* ((ffime-learning-directory (make-temp-file "ffime-learning-test" t))
          (ffime-learning-disabled-methods nil)
          (ffime-learning--by-method (make-hash-table :test #'equal)))
     (unwind-protect (progn ,@body)
       (delete-directory ffime-learning-directory t))))

(defun ffime-learning-test--candidates (&rest phrases)
  (mapcar (lambda (phrase) (make-ffime-candidate :phrase phrase :score 10)) phrases))

(defun ffime-learning-test--phrases (candidates)
  (mapcar #'ffime-candidate-phrase candidates))

(ert-deftest ffime-learning-picked-candidates-move-to-the-front ()
  (let ((learning (make-ffime-learning))
        (candidates (ffime-learning-test--candidates "a" "b" "c")))
    (should (equal (ffime-learning-test--phrases
                    (ffime-learning-rerank learning "x" candidates))
                   '("a" "b" "c")))
    (ffime-learning-record learning "x" "c")
    (should (equal (ffime-learning-test--phrases
                    (ffime-learning-rerank learning "x" candidates))
                   '("c" "a" "b")))
    ;; another code is not affected
    (should (equal (ffime-learning-test--phrases
                    (ffime-learning-rerank learning "y" candidates))
                   '("a" "b" "c")))))

(ert-deftest ffime-learning-more-picks-win ()
  (let ((learning (make-ffime-learning))
        (candidates (ffime-learning-test--candidates "a" "b" "c")))
    (ffime-learning-record learning "x" "b")
    (ffime-learning-record learning "x" "c")
    (ffime-learning-record learning "x" "c")
    (should (equal (ffime-learning-test--phrases
                    (ffime-learning-rerank learning "x" candidates))
                   '("c" "b" "a")))))

(ert-deftest ffime-learning-empty-code-is-not-recorded ()
  (let ((learning (make-ffime-learning)))
    (ffime-learning-record learning "" "a")
    (should (zerop (hash-table-count (ffime-learning-table learning))))))

(ert-deftest ffime-learning-file-round-trip ()
  (ffime-learning-test--with-clean-state
   (let* ((file (expand-file-name "m-learned.tsv" ffime-learning-directory))
          (learning (make-ffime-learning :file file)))
     (ffime-learning-record learning "ni hao" "你好")
     (ffime-learning-record learning "ni hao" "你好")
     (ffime-learning-save learning)
     (let ((loaded (ffime-learning-load file)))
       (should (= (car (gethash "ni hao\t你好" (ffime-learning-table loaded))) 2)))
     (should-not (ffime-learning-dirty learning)))))

(ert-deftest ffime-learning-disabled-method-has-no-table ()
  (ffime-learning-test--with-clean-state
   (let ((ffime-learning-disabled-methods '("cmn-hans")))
     (should-not (ffime-learning-for "cmn-hans"))
     (should (ffime-learning-for "cmn-hant")))))

(ert-deftest ffime-learning-method-learns-and-remembers ()
  (ffime-learning-test--with-clean-state
   ;; ni -> 你 泥 尼 ...; pick 泥 (2) twice, then SPC gives 泥
   (should (equal (car (ffime-pinyin-test--run-method "cmn-fixture" ?n "i2")) (list ?泥)))
   (should (equal (car (ffime-pinyin-test--run-method "cmn-fixture" ?n "i ")) (list ?泥)))
   ;; the picks are written when the method is switched off
   (ffime-learning-save-all)
   (should (file-exists-p (expand-file-name "cmn-fixture-learned.tsv"
                                            ffime-learning-directory)))
   ;; a fresh session reads them
   (clrhash ffime-learning--by-method)
   (should (equal (car (ffime-pinyin-test--run-method "cmn-fixture" ?n "i ")) (list ?泥)))))

(ert-deftest ffime-learning-disabled-method-keeps-the-dictionary-order ()
  (ffime-learning-test--with-clean-state
   (let ((ffime-learning-disabled-methods '("cmn-fixture")))
     (ffime-pinyin-test--run-method "cmn-fixture" ?n "i2")
     (should (equal (car (ffime-pinyin-test--run-method "cmn-fixture" ?n "i "))
                    (list ?你))))))

(ert-deftest ffime-learning-top-up-records-the-code-before-the-new-key ()
  (let* ((dictionary (make-ffime-dictionary :separator ""))
         (learning (make-ffime-learning))
         (c (make-ffime-conversion-composer
             :parser #'ffime-conversion-parse-characters
             :converter (make-ffime-dictionary-converter :dictionary dictionary)
             :key-chars "abcd" :separator "" :top-up t :learning learning)))
    (dolist (row '(("ab" "X" 1) ("abc" "Y" 2) ("d" "Z" 1)))
      (ffime-dictionary-add dictionary (make-ffime-entry :code (nth 0 row) :phrase (nth 1 row)
                                                         :frequency (nth 2 row))))
    (seq-doseq (key "abcd") (ffime-compose-key c key))
    (should (gethash "a b c\tY" (ffime-learning-table learning)))
    (should-not (gethash "a b c d\tY" (ffime-learning-table learning)))))

(provide 'ffime-learning-test)
;;; ffime-learning-test.el ends here
