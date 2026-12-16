;;; ffime-hangul-test.el --- Hangul composer tests  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defun ffime-hangul-test--type (keys)
  "Type KEYS into a fresh composer; return committed text plus final preedit."
  (let ((c (make-ffime-hangul-composer)) (out ""))
    (seq-doseq (k keys)
      (setq out (concat out (ffime-compose-key c k))))
    (concat out (ffime-compose-finish c))))

(ert-deftest ffime-hangul-render-arithmetic ()
  (should (equal (ffime-hangul--render '(?ㅎ ?ㅏ ?ㄴ)) "한"))
  (should (equal (ffime-hangul--render '(?ㄱ ?ㅏ)) "가"))
  (should (equal (ffime-hangul--render '(?ㅎ ?ㅏ)) "하"))
  (should (equal (ffime-hangul--render '(?ㄱ)) "ㄱ"))
  (should (equal (ffime-hangul--render '(?ㅗ ?ㅏ)) "ㅘ")))

(ert-deftest ffime-hangul-words ()
  (should (equal (ffime-hangul-test--type "gksrmf") "한글"))
  (should (equal (ffime-hangul-test--type "dkssud") "안녕"))
  (should (equal (ffime-hangul-test--type "ekfr") "닭"))
  (should (equal (ffime-hangul-test--type "Rk") "까")))

(ert-deftest ffime-hangul-final-moves-to-next-syllable ()
  (should (equal (ffime-hangul-test--type "gksk") "하나"))
  (should (equal (ffime-hangul-test--type "ekfrk") "달가"))
  (should (equal (ffime-hangul-test--type "rkrtj") "각서")))

(ert-deftest ffime-hangul-compound-vowel ()
  (should (equal (ffime-hangul-test--type "ghk") "화"))
  (should (equal (ffime-hangul-test--type "dnj") "워")))

(ert-deftest ffime-hangul-non-hangul-key ()
  (should (equal (ffime-hangul-test--type "gk1") "하1"))
  (should (equal (ffime-hangul-test--type "gk ") "하 ")))

(ert-deftest ffime-hangul-backspace-removes-one-jamo ()
  (let ((c (make-ffime-hangul-composer)))
    (seq-doseq (k "ghk") (ffime-compose-key c k))
    (should (equal (ffime-compose-preedit c) "화"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) "호"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) "ㅎ"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) ""))
    (should-not (ffime-compose-backspace c))))

;;; Through the real key loop

(defun ffime-hangul-test--loop (first rest)
  (with-temp-buffer
    (activate-input-method "kor-kore-kbd")
    (let ((unread-command-events (listify-key-sequence rest)))
      (list (ffime-input-method first) unread-command-events))))

(ert-deftest ffime-hangul-loop-return-passes-through ()
  (should (equal (ffime-hangul-test--loop ?g "ksrmf\r")
                 (list (append "한글" nil) '(?\r)))))

(ert-deftest ffime-hangul-loop-space-is-inserted ()
  (should (equal (ffime-hangul-test--loop ?g "k ")
                 (list (append "하 " nil) nil))))

(ert-deftest ffime-hangul-loop-backspace ()
  (should (equal (ffime-hangul-test--loop ?g "ks\d\C-g")
                 (list nil nil))))

(ert-deftest ffime-hangul-display-keeps-finished-syllables-visible ()
  (with-temp-buffer
    (activate-input-method "kor-kore-kbd")
    (let* ((seen nil)
           (orig (symbol-function 'read-key-sequence))
           (unread-command-events (listify-key-sequence "ksrm\r")))
      (cl-letf (((symbol-function 'read-key-sequence)
                 (lambda (&rest args)
                   (push (substring-no-properties
                          (overlay-get ffime--overlay 'after-string))
                         seen)
                   (apply orig args))))
        (ffime-input-method ?g))
      (should (equal (reverse seen) '("ㅎ" "하" "한" "한ㄱ" "한그"))))))

(provide 'ffime-hangul-test)
;;; ffime-hangul-test.el ends here
