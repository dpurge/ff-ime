;;; ffime-engine-pinyin.el --- Shuangpin keys to pinyin syllables  -*- lexical-binding: t; -*-

;; Shuangpin writes one syllable with two keys: an initial key and a final
;; key.  A scheme is just two tables (key -> initial, key -> possible finals)
;; plus the set of legal syllables; the parser tries every final a key can
;; mean and keeps the spellings that are legal syllables.  Another layout is
;; another pair of tables.  The parser outputs `ffime-token's; it knows
;; nothing about dictionaries.
;;
;; u-umlaut is written v in syllables and dictionary codes (lv, nve).

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-converter)

(cl-defstruct ffime-shuangpin-scheme
  initials    ; alist key-string -> initial-string
  finals      ; alist key-string -> list of final strings
  zero-key    ; key that introduces a syllable without initial
  syllables)  ; hash table of legal toneless syllables

(defconst ffime-shuangpin--microsoft-initials
  '(("b" . "b") ("p" . "p") ("m" . "m") ("f" . "f") ("d" . "d") ("t" . "t")
    ("n" . "n") ("l" . "l") ("g" . "g") ("k" . "k") ("h" . "h") ("j" . "j")
    ("q" . "q") ("x" . "x") ("z" . "z") ("c" . "c") ("s" . "s") ("r" . "r")
    ("y" . "y") ("w" . "w") ("i" . "ch") ("u" . "sh") ("v" . "zh")))

(defconst ffime-shuangpin--microsoft-finals
  '(("a" "a") ("b" "ou") ("c" "iao") ("d" "uang" "iang") ("e" "e")
    ("f" "en") ("g" "eng") ("h" "ang") ("i" "i") ("j" "an") ("k" "ao")
    ("l" "ai") ("m" "ian") ("n" "in") ("o" "uo" "o") ("p" "un") ("q" "iu")
    ("r" "uan" "er") ("s" "iong" "ong") ("t" "ue") ("u" "u") ("v" "ve" "ui")
    ("w" "ia" "ua") ("x" "ie") ("y" "uai" "v") ("z" "ei") (";" "ing")))

(defun ffime-pinyin-load-syllables (file)
  "Read the legal syllables from FILE (one per line, # comments) into a set."
  (let ((set (make-hash-table :test #'equal)))
    (with-temp-buffer
      (let ((coding-system-for-read 'utf-8))
        (insert-file-contents file))
      (dolist (line (split-string (buffer-string) "\n" t))
        (unless (string-prefix-p "#" line)
          (puthash (string-trim line) t set))))
    set))

(defun ffime-shuangpin-microsoft (syllables-file)
  "Return the Microsoft Shuangpin scheme using the syllables in SYLLABLES-FILE."
  (make-ffime-shuangpin-scheme
   :initials ffime-shuangpin--microsoft-initials
   :finals ffime-shuangpin--microsoft-finals
   :zero-key "o"
   :syllables (ffime-pinyin-load-syllables syllables-file)))

(defun ffime-shuangpin--spellings (initial final)
  "Return the spellings INITIAL and FINAL may stand for; the caller filters."
  (let ((spellings (list (concat initial final))))
    ;; After j q x y, u-umlaut is written u: jv -> ju, jve -> jue.
    (when (and (member initial '("j" "q" "x" "y")) (string-prefix-p "v" final))
      (push (concat initial "u" (substring final 1)) spellings))
    ;; One key serves ue and ve: nt is nve, jt is jue.
    (when (equal final "ue")
      (push (concat initial "ve") spellings))
    spellings))

(defun ffime-shuangpin--initial (scheme key)
  "Return the initial string for KEY, \"\" for the zero-initial key, or nil."
  (if (equal key (ffime-shuangpin-scheme-zero-key scheme))
      ""
    (cdr (assoc key (ffime-shuangpin-scheme-initials scheme)))))

(defun ffime-shuangpin--syllables (scheme initial final-key)
  "Return the legal syllables INITIAL plus the final(s) on FINAL-KEY can be."
  (let ((legal nil))
    (dolist (final (cdr (assoc final-key (ffime-shuangpin-scheme-finals scheme))))
      (dolist (spelling (ffime-shuangpin--spellings initial final))
        (when (gethash spelling (ffime-shuangpin-scheme-syllables scheme))
          (cl-pushnew spelling legal :test #'equal))))
    (nreverse legal)))

(defun ffime-shuangpin-parse (scheme keys)
  "Parse the key string KEYS with SCHEME.
Return (SLOTS . PENDING) or nil when KEYS contain an impossible pair.
SLOTS is a list of token lists, one per complete syllable.  PENDING is the
initial typed last and still waiting for its final key, or nil."
  (let ((i 0) (n (length keys)) (slots nil) (pending nil) (valid t))
    (while (and valid (< i n))
      (let* ((key (string (aref keys i)))
             (initial (ffime-shuangpin--initial scheme key)))
        (cond
         ((null initial) (setq valid nil))
         ((= (1+ i) n)
          (setq pending (if (string-empty-p initial) key initial) i n))
         (t
          (let ((syllables (ffime-shuangpin--syllables
                            scheme initial (string (aref keys (1+ i))))))
            (if (null syllables)
                (setq valid nil)
              (push (mapcar (lambda (text)
                              (make-ffime-token :text text :type 'pinyin-syllable))
                            syllables)
                    slots)
              (setq i (+ i 2))))))))
    (when valid
      (cons (nreverse slots) pending))))

(provide 'ffime-engine-pinyin)
;;; ffime-engine-pinyin.el ends here
