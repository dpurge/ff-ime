;;; ffime-pinyin-test.el --- Shuangpin parser, converter, composer  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defconst ffime-pinyin-test--tests
  (file-name-directory (or load-file-name buffer-file-name)))

(defconst ffime-pinyin-test--data
  (expand-file-name "../dictionaries/"
                    (file-name-directory (or load-file-name buffer-file-name))))

(defvar ffime-pinyin-test--scheme
  (ffime-shuangpin-microsoft
   (expand-file-name "pinyin-syllables.txt" ffime-pinyin-test--data)))

(defun ffime-pinyin-test--parse (keys)
  "Return (SYLLABLE-LISTS . PENDING) of KEYS as plain strings, or nil."
  (when-let* ((parsed (ffime-shuangpin-parse ffime-pinyin-test--scheme keys)))
    (cons (mapcar (lambda (slot) (mapcar #'ffime-token-text slot)) (car parsed))
          (cdr parsed))))

;;; Parser

(ert-deftest ffime-shuangpin-basic-syllables ()
  (should (equal (ffime-pinyin-test--parse "nihk") '((("ni") ("hao")) . nil)))
  (should (equal (ffime-pinyin-test--parse "vs") '((("zhong")) . nil)))
  (should (equal (ffime-pinyin-test--parse "ui") '((("shi")) . nil)))
  (should (equal (ffime-pinyin-test--parse "go") '((("guo")) . nil)))
  (should (equal (ffime-pinyin-test--parse "wo") '((("wo")) . nil)))
  (should (equal (ffime-pinyin-test--parse "xt") '((("xue")) . nil))))

(ert-deftest ffime-shuangpin-zero-initial ()
  (should (equal (ffime-pinyin-test--parse "oj") '((("an")) . nil)))
  (should (equal (ffime-pinyin-test--parse "or") '((("er")) . nil)))
  (should (equal (ffime-pinyin-test--parse "oo") '((("o")) . nil))))

(ert-deftest ffime-shuangpin-umlaut-spelling ()
  (should (equal (ffime-pinyin-test--parse "ly") '((("lv")) . nil)))
  (should (equal (ffime-pinyin-test--parse "nt") '((("nve")) . nil)))
  (should (equal (ffime-pinyin-test--parse "jt") '((("jue")) . nil)))
  (should (equal (ffime-pinyin-test--parse "jy") '((("ju")) . nil))))

(ert-deftest ffime-shuangpin-pending-initial ()
  (should (equal (ffime-pinyin-test--parse "n") '(nil . "n")))
  (should (equal (ffime-pinyin-test--parse "nih") '((("ni")) . "h")))
  (should (equal (ffime-pinyin-test--parse "u") '(nil . "sh")))
  (should (equal (ffime-pinyin-test--parse "") '(nil . nil))))

(ert-deftest ffime-shuangpin-impossible-input ()
  (should-not (ffime-pinyin-test--parse "bb"))    ; "bou" is not a syllable
  (should-not (ffime-pinyin-test--parse "aa"))    ; `a' is not an initial key
  (should-not (ffime-pinyin-test--parse "nibb")))

(ert-deftest ffime-shuangpin-ambiguous-key-keeps-every-legal-syllable ()
  (should (equal (ffime-pinyin-test--parse "lo") '((("luo" "lo")) . nil))))

;;; Converter

(defun ffime-pinyin-test--converter ()
  (make-ffime-dictionary-converter
   :dictionary (ffime-dictionary-load-tsv
                (expand-file-name "fixtures/cmn-fixture.tsv" ffime-pinyin-test--tests)
                :language 'cmn)))

(defun ffime-pinyin-test--convert (keys)
  (mapcar #'ffime-candidate-phrase
          (ffime-convert (ffime-pinyin-test--converter)
                         (car (ffime-shuangpin-parse ffime-pinyin-test--scheme keys)))))

(ert-deftest ffime-convert-exact-before-completions ()
  (should (equal (ffime-pinyin-test--convert "ni")
                 '("你" "泥" "尼" "你好" "你好吗")))
  (should (equal (ffime-pinyin-test--convert "nihk") '("你好" "你好吗")))
  (should (equal (ffime-pinyin-test--convert "lo") nil)))

(ert-deftest ffime-convert-uses-alternatives-of-ambiguous-slot ()
  ;; "lo" is luo or lo; the sample dictionary has neither, so use an extra entry.
  (let* ((dictionary (make-ffime-dictionary)))
    (ffime-dictionary-add dictionary (make-ffime-entry :code "luo" :phrase "落" :frequency 1))
    (ffime-dictionary-add dictionary (make-ffime-entry :code "lo" :phrase "咯" :frequency 2))
    (should (equal (mapcar #'ffime-candidate-phrase
                           (ffime-convert
                            (make-ffime-dictionary-converter :dictionary dictionary)
                            (car (ffime-shuangpin-parse ffime-pinyin-test--scheme "lo"))))
                   '("咯" "落")))))

;;; Composer

(defun ffime-pinyin-test--composer ()
  (make-ffime-conversion-composer
   :parser (lambda (keys) (ffime-shuangpin-parse ffime-pinyin-test--scheme keys))
   :converter (ffime-pinyin-test--converter)
   :key-chars "abcdefghijklmnopqrstuvwxyz;"
   :page-size 2))

(defun ffime-pinyin-test--type (keys)
  "Type KEYS; return (COMMITTED . PREEDIT-AND-STATUS)."
  (let ((c (ffime-pinyin-test--composer)) (out ""))
    (seq-doseq (k keys)
      (setq out (concat out (ffime-compose-key c k))))
    (list out (ffime-compose-preedit c) (ffime-compose-status c))))

(ert-deftest ffime-pinyin-composer-shows-syllables-and-candidates ()
  (should (equal (ffime-pinyin-test--type "nihk")
                 '("" "ni hao" "1.你好 2.你好吗")))
  (should (equal (ffime-pinyin-test--type "nih") '("" "ni h" ""))))

(ert-deftest ffime-pinyin-composer-selects ()
  (should (equal (car (ffime-pinyin-test--type "nihk ")) "你好"))
  (should (equal (car (ffime-pinyin-test--type "nihk2")) "你好吗"))
  (should (equal (car (ffime-pinyin-test--type "ni2")) "泥")))

(ert-deftest ffime-pinyin-composer-pages ()
  (let ((c (ffime-pinyin-test--composer)))
    (seq-doseq (k "ni") (ffime-compose-key c k))
    (should (ffime-compose-page c 'next))
    (should (equal (ffime-compose-status c) "1.尼 2.你好 (2/3; Tab/S-Tab)"))
    (ffime-compose-page c 'next)
    (ffime-compose-page c 'next)                     ; the last page stays
    (ffime-compose-page c 'previous)
    (should (equal (ffime-compose-status c) "1.尼 2.你好 (2/3; Tab/S-Tab)"))
    (should (equal (ffime-compose-key c ?1) "尼"))))

(ert-deftest ffime-pinyin-composer-page-keys-do-nothing-without-a-second-page ()
  (let ((c (ffime-pinyin-test--composer)))
    (should-not (ffime-compose-page c 'next))        ; no candidates
    (seq-doseq (k "hk") (ffime-compose-key c k))     ; hao: 好 号, one page
    (should-not (ffime-compose-page c 'next))
    (should-not (ffime-compose-page c 'previous))))

(ert-deftest ffime-pinyin-composer-equals-and-minus-are-plain-characters ()
  (should (equal (car (ffime-pinyin-test--type "ni=")) "你="))
  (should (equal (car (ffime-pinyin-test--type "ni-")) "你-")))

(ert-deftest ffime-pinyin-composer-backspace ()
  (let ((c (ffime-pinyin-test--composer)))
    (seq-doseq (k "nihk") (ffime-compose-key c k))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) "ni h"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-status c) "1.你 2.泥 (1/3; Tab/S-Tab)"))
    (ffime-compose-backspace c)
    (ffime-compose-backspace c)
    (should-not (ffime-compose-backspace c))))

(ert-deftest ffime-pinyin-composer-keys-outside-the-method ()
  (should (equal (car (ffime-pinyin-test--type "1")) "1"))          ; no candidates: literal
  (should (equal (car (ffime-pinyin-test--type ";")) ";"))          ; not a start key
  (should (equal (car (ffime-pinyin-test--type "a")) "a"))
  (should (equal (car (ffime-pinyin-test--type "nihk,")) "你好,"))  ; commits best
  (should (equal (ffime-pinyin-test--type "bb") '("" "b" "")))      ; "bou": ignored
  (should (equal (ffime-compose-finish (let ((c (ffime-pinyin-test--composer)))
                                         (seq-doseq (k "nihk") (ffime-compose-key c k))
                                         c))
                 "nihk")))

;;; Ten candidates per page, picked with 0-9 (the Mandarin methods)

(ert-deftest ffime-mandarin-methods-offer-ten-candidates ()
  (dolist (id '("cmn-hans" "cmn-hant"))
    (let ((composer (funcall (ffime-method-make-composer (gethash id ffime-methods)))))
      (should (= 10 (ffime-conversion-composer-page-size composer)))
      (should (equal "1234567890" (ffime-conversion-composer-select-keys composer))))))

(ert-deftest ffime-conversion-picks-the-ten-with-keys-0-9 ()
  (let* ((dictionary (make-ffime-dictionary)))
    (dotimes (n 12)
      (ffime-dictionary-add
       dictionary
       (make-ffime-entry :code "ni" :phrase (format "c%d" (1+ n))
                         :frequency (- 100 n))))
    (let ((c (make-ffime-conversion-composer
              :parser (lambda (keys) (ffime-shuangpin-parse ffime-pinyin-test--scheme keys))
              :converter (make-ffime-dictionary-converter :dictionary dictionary)
              :key-chars "abcdefghijklmnopqrstuvwxyz;"
              :page-size 10
              :select-keys "1234567890"))
          (out ""))
      (seq-doseq (k "ni") (setq out (concat out (ffime-compose-key c k))))
      ;; The whole page shows, with the paging keys named.
      (should (equal (ffime-compose-status c)
                     "1.c1 2.c2 3.c3 4.c4 5.c5 6.c6 7.c7 8.c8 9.c9 10.c10 (1/2; Tab/S-Tab)"))
      ;; 0 picks the tenth candidate of the page.
      (should (equal (ffime-compose-key c ?0) "c10"))
      ;; 1-9 pick the candidates they number.
      (seq-doseq (k "ni") (ffime-compose-key c k))
      (should (equal (ffime-compose-key c ?3) "c3"))
      ;; Page Down turns the page, then a digit picks on that page.
      (seq-doseq (k "ni") (ffime-compose-key c k))
      (should (ffime-compose-page c 'next))
      (should (equal (ffime-compose-status c) "1.c11 2.c12 (2/2; Tab/S-Tab)"))
      (should (equal (ffime-compose-key c ?2) "c12")))))

;;; Through the real key loop, including the candidate line on screen

;; A method on the small fixture dictionary, so that these tests do not depend
;; on the content of the production dictionaries.
(ffime-cmn-register "cmn-fixture" "Test method on the fixture dictionary."
                    (expand-file-name "fixtures/cmn-fixture.tsv"
                                      ffime-pinyin-test--tests))

(defun ffime-pinyin-test--run-method (method first rest)
  "Run METHOD's key loop; return (EVENTS PREEDITS MESSAGES), newest first."
  (with-temp-buffer
    (activate-input-method method)
    (let ((preedits nil) (messages nil) (orig (symbol-function 'read-key-sequence))
          (unread-command-events (listify-key-sequence rest)) events)
      (cl-letf (((symbol-function 'message)
                 (lambda (format-string &rest args)
                   (push (and format-string (apply #'format format-string args))
                         messages)))
                ((symbol-function 'read-key-sequence)
                 (lambda (&rest args)
                   (push (substring-no-properties
                          (overlay-get ffime--overlay 'after-string))
                         preedits)
                   (apply orig args))))
        (setq events (ffime-input-method first)))
      (list events preedits messages (buffer-string)))))

(ert-deftest ffime-cmn-method-end-to-end ()
  (pcase-let ((`(,events ,preedits ,messages ,text)
               (ffime-pinyin-test--run-method "cmn-fixture" ?n "ihk ")))
    (should (equal events (list ?你 ?好)))
    (should (equal (car preedits) "ni hao"))
    (should (member "1.你好 2.你好吗" messages))
    (should (null (car messages)))            ; echo area cleared at the end
    (should (equal text ""))))                ; the preedit is not in the text

;; A method with two candidates per page, to drive paging through the key loop.
(ffime-register-method
 (make-ffime-method
  :name "cmn-fixture-paged" :title "cmn-fixture-paged<"
  :description "Test method: two candidates per page."
  :make-composer #'ffime-pinyin-test--composer
  :keymap ffime-minimal-mode-map))

(defun ffime-pinyin-test--run-paged (first rest)
  "Run the paged test method; return (EVENTS MESSAGES LEFTOVER-KEYS)."
  (let ((ffime-learning-disabled-methods '("cmn-fixture-paged")))
    (with-temp-buffer
      (activate-input-method "cmn-fixture-paged")
      (let ((messages nil) (unread-command-events (listify-key-sequence rest)) events)
        (cl-letf (((symbol-function 'message)
                   (lambda (format-string &rest args)
                     (push (and format-string (apply #'format format-string args))
                           messages))))
          (setq events (ffime-input-method first)))
        (list events messages unread-command-events)))))

(ert-deftest ffime-page-keys-turn-the-page-in-the-key-loop ()
  (dolist (key (list [next] [?\t]))
    (pcase-let ((`(,events ,messages ,_)
                 (ffime-pinyin-test--run-paged ?n (vconcat "i" key "1"))))
      (should (member "1.尼 2.你好 (2/3; Tab/S-Tab)" messages))
      (should (equal events (list ?尼))))))

(ert-deftest ffime-page-key-with-one-page-is-passed-on ()
  (pcase-let ((`(,events ,_ ,leftover) (ffime-pinyin-test--run-paged ?h "k\t")))
    (should (equal events (list ?h ?k)))             ; the typed keys, as for any key
    (should (equal leftover (list ?\t)))))           ; Tab goes back to Emacs

;;; Plain kana: F6 hiragana, F7 katakana, F8 half-width katakana

(defun ffime-pinyin-test--run-keys (method first rest)
  "Run METHOD's key loop; return (EVENTS LEFTOVER-KEYS)."
  (let ((ffime-learning-disabled-methods (list method)))
    (with-temp-buffer
      (activate-input-method method)
      (let ((unread-command-events (listify-key-sequence rest)) events)
        (setq events (ffime-input-method first))
        (list events unread-command-events)))))

(ert-deftest ffime-function-keys-commit-plain-kana ()
  (pcase-dolist (`(,key ,text) '(([f6] "にほんご") ([f7] "ニホンゴ") ([f8] "ﾆﾎﾝｺﾞ")))
    (should (equal (car (ffime-pinyin-test--run-keys
                         "jpn-jpan" ?n (vconcat "ihongo" key)))
                   (string-to-list text)))))

(ert-deftest ffime-plain-katakana-keeps-the-long-vowel-mark-and-small-kana ()
  (should (equal (car (ffime-pinyin-test--run-keys "jpn-jpan" ?k (vconcat "a-xtu" [f7])))
                 (string-to-list "カーッ"))))

(ert-deftest ffime-function-key-without-kana-is-passed-on ()
  (pcase-let ((`(,events ,leftover)
               (ffime-pinyin-test--run-keys "cmn-fixture-paged" ?n (vconcat "i" [f7]))))
    (should (equal events (list ?n ?i)))
    (should (equal leftover (list 'f7)))))

(ert-deftest ffime-candidates-stay-out-of-the-text-line ()
  (pcase-let ((`(,_ ,preedits ,_ ,_)
               (ffime-pinyin-test--run-method "cmn-fixture" ?n "ihk ")))
    (should-not (cl-some (lambda (p) (string-match-p "1\\." p)) preedits))))

(ert-deftest ffime-cmn-hant-uses-its-own-dictionary ()
  (should (equal (car (ffime-pinyin-test--run-method "cmn-hant" ?x "xxx "))
                 (list ?謝 ?謝)))
  (should (equal (car (ffime-pinyin-test--run-method "cmn-hans" ?x "xxx "))
                 (list ?谢 ?谢)))
  (should (equal (car (ffime-pinyin-test--run-method "cmn-hant" ?m "a2"))
                 (list ?媽))))

(provide 'ffime-pinyin-test)
;;; ffime-pinyin-test.el ends here
