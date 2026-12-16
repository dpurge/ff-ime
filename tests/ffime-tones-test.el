;;; ffime-tones-test.el --- Tone digits and tone-aware candidates  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defconst ffime-tones-test--dir
  (file-name-directory (or load-file-name buffer-file-name)))

(defvar ffime-tones-test--scheme
  (ffime-shuangpin-microsoft
   (expand-file-name "../dictionaries/pinyin-syllables.txt" ffime-tones-test--dir)))

(defun ffime-tones-test--composer ()
  "A tone composer on the frozen fixture dictionary."
  (make-ffime-conversion-composer
   :parser (lambda (keys) (ffime-tones-parse ffime-tones-test--scheme keys))
   :converter (make-ffime-tone-converter
               :inner (make-ffime-dictionary-converter
                       :dictionary (ffime-dictionary-load-tsv
                                    (expand-file-name "fixtures/cmn-fixture.tsv"
                                                      ffime-tones-test--dir)
                                    :language 'cmn)))
   :render-token #'ffime-tones-render
   :select-keys "!@#$%"
   :key-chars "abcdefghijklmnopqrstuvwxyz;12345"))

(defun ffime-tones-test--type (keys)
  "Type KEYS; return (COMMITTED PREEDIT PHRASES-ON-SCREEN)."
  (let ((c (ffime-tones-test--composer)) (out ""))
    (seq-doseq (k keys)
      (when-let* ((r (ffime-compose-key c k))) (setq out (concat out r))))
    (list out (ffime-compose-preedit c)
          (mapcar #'ffime-candidate-phrase
                  (when-let* ((l (ffime-conversion-composer-candidates c)))
                    (ffime-candidate-list-items l))))))

(ert-deftest ffime-tones-mark-placement ()
  (should (equal (ffime-tones-mark "ni" 3) "nǐ"))
  (should (equal (ffime-tones-mark "hao" 3) "hǎo"))
  (should (equal (ffime-tones-mark "gou" 3) "gǒu"))
  (should (equal (ffime-tones-mark "liu" 2) "liú"))
  (should (equal (ffime-tones-mark "hui" 4) "huì"))
  (should (equal (ffime-tones-mark "lv" 4) "lǜ"))
  (should (equal (ffime-tones-mark "ma" 5) "ma"))
  (should (equal (ffime-tones-mark "nv" nil) "nü")))

(ert-deftest ffime-tones-of-entry-reads-the-transcription ()
  (should (equal (ffime-tones-of-entry "ni hao" "nǐ hǎo") '(3 3)))
  (should (equal (ffime-tones-of-entry "wo men" "wǒmen") '(3 5)))
  (should (equal (ffime-tones-of-entry "lv" "lǜ") '(4)))
  (should (equal (ffime-tones-of-entry "xie xie" "xièxie") '(4 5)))
  (should-not (ffime-tones-of-entry "ni" "hǎo"))
  (should-not (ffime-tones-of-entry "ni" "")))

(ert-deftest ffime-tones-parse-attaches-tones ()
  (pcase-let ((`(,slots . ,pending)
               (ffime-tones-parse ffime-tones-test--scheme "ni3hk")))
    (should (null pending))
    (should (equal (mapcar (lambda (s) (ffime-token-features (car s))) slots)
                   '((:tone 3) nil))))
  (should-not (ffime-tones-parse ffime-tones-test--scheme "3"))
  (should-not (ffime-tones-parse ffime-tones-test--scheme "n3"))
  (should-not (ffime-tones-parse ffime-tones-test--scheme "ni33")))

(ert-deftest ffime-tones-preedit-shows-marks ()
  (should (equal (nth 1 (ffime-tones-test--type "ni3hk3")) "nǐ hǎo"))
  (should (equal (nth 1 (ffime-tones-test--type "ni3hk")) "nǐ hao"))
  (should (equal (nth 1 (ffime-tones-test--type "ni3h")) "nǐ h")))

(ert-deftest ffime-tones-filter-candidates ()
  (should (equal (nth 2 (ffime-tones-test--type "ni3")) '("你" "你好" "你好吗")))
  (should (equal (nth 2 (ffime-tones-test--type "ni2")) '("泥" "尼")))
  (should (equal (nth 2 (ffime-tones-test--type "ni3hk3")) '("你好" "你好吗")))
  (should (equal (nth 2 (ffime-tones-test--type "wo3me5")) nil))
  (should (equal (nth 2 (ffime-tones-test--type "ni")) '("你" "泥" "尼" "你好" "你好吗"))))

(ert-deftest ffime-tones-no-match-falls-back-to-all ()
  (should (equal (nth 2 (ffime-tones-test--type "ni1"))
                 '("你" "泥" "尼" "你好" "你好吗"))))

(ert-deftest ffime-tones-neutral-and-selection ()
  (should (equal (nth 2 (ffime-tones-test--type "ma5")) '("吗")))
  (should (equal (car (ffime-tones-test--type "ma5 ")) "吗"))
  (should (equal (car (ffime-tones-test--type "ni3!")) "你")))

(ert-deftest ffime-cmn-hans-tone-end-to-end ()
  (should (equal (car (ffime-pinyin-test--run-method "cmn-hans-tone" ?n "i3hk3 "))
                 (list ?你 ?好)))
  ;; hant has no one-syllable "xie"; xie4 offers the word xièxie as a completion
  (should (equal (car (ffime-pinyin-test--run-method "cmn-hant-tone" ?x "x4 "))
                 (list ?謝 ?謝))))

(provide 'ffime-tones-test)
;;; ffime-tones-test.el ends here
