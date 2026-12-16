;;; ffime-devanagari-test.el --- Devanagari composer tests  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defun ffime-dev-test--type (keys)
  "Type KEYS into a fresh composer; return everything it would commit."
  (let ((c (make-ffime-devanagari-composer)) (out ""))
    (seq-doseq (k keys)
      (setq out (concat out (ffime-compose-key c k))))
    (concat out (ffime-compose-finish c))))

(defmacro ffime-dev-test--cases (&rest cases)
  `(progn ,@(mapcar (lambda (case)
                      `(should (equal (ffime-dev-test--type ,(car case)) ,(cadr case))))
                    cases)))

(ert-deftest ffime-devanagari-inherent-vowel-and-signs ()
  (ffime-dev-test--cases
   ("k" "क") ("ka" "क") ("kA" "का") ("ki" "कि") ("kI" "की") ("ku" "कु")
   ("kU" "कू") ("ke" "के") ("kE" "कै") ("ko" "को") ("kO" "कौ") ("kq" "कृ")
   ("kQ" "कॄ") ("kL" "कॢ") ("kLY" "कॣ")))

(ert-deftest ffime-devanagari-independent-vowels-by-context ()
  (ffime-dev-test--cases
   ("a" "अ") ("A" "आ") ("i" "इ") ("O" "औ") ("q" "ऋ") ("LY" "ॡ")
   ("kAi" "काइ")        ; vowel after a vowel sign is independent
   ("kai" "कइ")         ; and after a consonant closed with `a'
   ("k`i" "कइ")         ; ` forces the independent vowel
   ("k`A" "कआ")))

(ert-deftest ffime-devanagari-virama-and-conjuncts ()
  (ffime-dev-test--cases
   ("kR" "क्ष")         ; क + ् + ष, the example of the design brief
   ("kRa" "क्ष")
   ("kRA" "क्षा")
   ("k`" "क्")          ; explicit virama
   ("k`R" "क्ष")
   ("kt" "क्ट")
   ("ka" "क") ("kat" "कट")
   ("namaswe" "नमस्ते")
   ("hinxI" "हिन्दी")
   ("sstt" "स्स्ट्ट")))

(ert-deftest ffime-devanagari-unicode-order ()
  (ffime-dev-test--cases
   ("kM" "कं") ("kAM" "कां") ("kMA" "कां")      ; vowel sign always before the mark
   ("kzA" "काँ") ("kH" "कः") ("kMH" "कंः")
   ("kZ" "क़") ("kZA" "क़ा") ("kAZ" "का़")))

(ert-deftest ffime-devanagari-marks-block-auto-virama ()
  (ffime-dev-test--cases
   ("kMt" "कंट")))      ; no virama after an anusvara

(ert-deftest ffime-devanagari-digits-and-danda ()
  (ffime-dev-test--cases
   ("12" "१२") ("." "।") (".." "॥") ("..." "॰") ("k." "क।")))

(ert-deftest ffime-devanagari-other-keys-end-the-word ()
  (ffime-dev-test--cases
   ("ka " "क ") ("ka," "क,") ("kV" "कV") ("ka-kA" "क-का")))

(ert-deftest ffime-devanagari-backspace-removes-one-key ()
  (let ((c (make-ffime-devanagari-composer)))
    (seq-doseq (k "kRA") (ffime-compose-key c k))
    (should (equal (ffime-compose-preedit c) "क्षा"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) "क्ष"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) "क"))
    (ffime-compose-backspace c)
    (should (equal (ffime-compose-preedit c) ""))
    (should-not (ffime-compose-backspace c))))

(ert-deftest ffime-hin-deva-method-end-to-end ()
  (with-temp-buffer
    (activate-input-method "hin-deva")
    (let ((unread-command-events (listify-key-sequence "amaswe ")))
      (should (equal (ffime-input-method ?n)
                     (append "नमस्ते " nil))))))

(provide 'ffime-devanagari-test)
;;; ffime-devanagari-test.el ends here
