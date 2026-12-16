;;; ffime-hangul-rr-test.el --- Hangul romanization input  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defun ffime-rr-test--type (keys)
  "Type KEYS into a fresh composer; return everything it would commit."
  (let ((c (make-ffime-hangul-rr-composer)) (out ""))
    (seq-doseq (k keys) (setq out (concat out (ffime-compose-key c k))))
    (concat out (ffime-compose-finish c))))

(defmacro ffime-rr-test--cases (&rest cases)
  `(progn ,@(mapcar (lambda (case)
                      `(should (equal (ffime-rr-test--type ,(car case)) ,(cadr case))))
                    cases)))

(ert-deftest ffime-rr-words ()
  (ffime-rr-test--cases
   ("hanguk" "한국") ("hangeul" "한글") ("hangeur" "한글") ("hakgyo" "학교")
   ("habnida" "합니다") ("gamsahabnida" "감사합니다")
   ("annyeonghaseyo" "안녕하세요") ("eomeoni" "어머니") ("ilgi" "일기")
   ("issda" "있다") ("kkoch" "꽃") ("bukhan" "북한") ("gabs" "값")
   ("dalg" "닭") ("dalga" "달가") ("hakgyo" "학교")))

(ert-deftest ffime-rr-pronunciation-spelling-differs ()
  ;; letters of the spelling, not of the pronunciation
  (ffime-rr-test--cases
   ("hamnida" "함니다") ("hangugeo" "한구거")))

(ert-deftest ffime-rr-silent-ieung ()
  (ffime-rr-test--cases
   ("a" "아") ("i" "이") ("ai" "아이") ("a-i" "아이") ("ui" "의") ("u-i" "우이")
   ("oe" "외") ("o-e" "오에") ("hanguk-eo" "한국어") ("dalg-a" "닭아")
   ("bang-an" "방안") ("bangan" "반간") ("jung-ang" "중앙")))

(ert-deftest ffime-rr-final-only-letters ()
  (ffime-rr-test--cases
   ("bueokh" "부엌") ("bat" "받") ("bath" "밭") ("aph" "앞") ("bakk" "밖")
   ("bang" "방")))

(ert-deftest ffime-rr-double-and-aspirated-initials ()
  (ffime-rr-test--cases
   ("kkum" "꿈") ("ttal" "딸") ("ppang" "빵") ("ssi" "씨") ("jjim" "찜")
   ("chingu" "친구") ("kopi" "코피") ("tae" "태") ("pa" "파")))

(ert-deftest ffime-rr-lone-letters-and-literals ()
  (ffime-rr-test--cases
   ("k" "ㅋ") ("ng" "ㄴㄱ") ("a-" "아-") ("ha-b" "하-ㅂ")
   ("a b" "아 ㅂ") ("a." "아.") ("aF" "아F")))

(ert-deftest ffime-rr-backspace-removes-one-key ()
  (let ((c (make-ffime-hangul-rr-composer)))
    (seq-doseq (k "hanguk") (ffime-compose-key c k))
    (should (equal (ffime-compose-preedit c) "한국"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) "한구"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) "항"))    ; ng before no vowel is ㅇ
    (dotimes (_ 4) (ffime-compose-backspace c))
    (should (equal (ffime-compose-preedit c) ""))
    (should-not (ffime-compose-backspace c))))

(ert-deftest ffime-kor-kore-method-end-to-end ()
  (with-temp-buffer
    (activate-input-method "kor-kore")
    (let ((unread-command-events (listify-key-sequence "anguk-eo ")))
      (should (equal (ffime-input-method ?h) (append "한국어 " nil))))))

(ert-deftest ffime-kor-kore-kbd-keeps-working ()
  (with-temp-buffer
    (activate-input-method "kor-kore-kbd")
    (let ((unread-command-events (listify-key-sequence "ks\r")))
      (should (equal (ffime-input-method ?g) (list ?한))))))

(provide 'ffime-hangul-rr-test)
;;; ffime-hangul-rr-test.el ends here
