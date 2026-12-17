;;; ffime-engine-conjugation.el --- Japanese verb forms as dictionary entries  -*- lexical-binding: t; -*-

;; A verb is marked in the dictionary's metadata column with its class:
;;   pos=verb-ichidan                       食べる 見る
;;   pos=verb-godan-u/ku/gu/su/tsu/nu/bu/mu/ru   by the last kana of the verb
;;   pos=verb-godan-iku                     行く (て-form いって, not いいて)
;;   pos=verb-suru                          する, and 勉強する style verbs
;;   pos=verb-kuru                          来る
;;   pos=adj-i                              大きい: 大きくない 大きかった 大きくて 大きく
;;   pos=adj-ii                             いい and compounds (かっこいい, 格好いい,
;;                                          格好良い): よくない ...  A row of the word
;;                                          良い/よい itself is pos=adj-i
;; Verb forms: polite negative past te potential passive causative volitional
;; conditional (ば) tara (たら) imperative, then polite-past (ました),
;; polite-negative (ません), polite-negative-past (ませんでした),
;; polite-volitional (ましょう), negative-past (なかった), negative-te (なくて),
;; causative-passive (食べさせられる) and desire (食べたい).
;; I-adjective forms: negative past te adverb conditional (ければ) tara
;; (かったら) negative-past (くなかった).
;; `ffime-conjugation-expand' adds the polite, negative, past and te forms of
;; every such verb (and i-adjective) to the dictionary as ordinary entries, so lookup and
;; segmentation need no knowledge of grammar: たべます is just a word.
;;
;; The potential, passive, causative, causative-passive and desire forms are
;; verbs and adjectives themselves, so they get their own forms (食べさせられました,
;; 食べたくなかった).
;;
;; Each form is a rule: a reading suffix and a phrase suffix put after the
;; verb's stem (the verb without its last kana).  For kana endings the two
;; suffixes are the same; only 来る differs (き / こ in the reading, 来 stays).

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-dictionary)

(defconst ffime-conjugation--verb-forms
  '("polite" "negative" "past" "te" "potential" "passive" "causative"
    "volitional" "conditional" "tara" "imperative"
    "polite-past" "polite-negative" "polite-negative-past" "polite-volitional"
    "negative-past" "negative-te" "causative-passive" "desire")
  "Verb form names, in the order of the verb suffix lists below.
conditional is the ば form (食べれば), tara the たら form (食べたら).")

(defconst ffime-conjugation--adjective-forms
  '("negative" "past" "te" "adverb" "conditional" "tara" "negative-past")
  "I-adjective form names: 大きくない, 大きかった, 大きくて, 大きく, 大きければ,
大きかったら, 大きくなかった.")

(defconst ffime-conjugation--godan
  '(("u"   "う" "い" "わ" "え" "お" "って" "った")
    ("ku"  "く" "き" "か" "け" "こ" "いて" "いた")
    ("iku" "く" "き" "か" "け" "こ" "って" "った")
    ("gu"  "ぐ" "ぎ" "が" "げ" "ご" "いで" "いだ")
    ("su"  "す" "し" "さ" "せ" "そ" "して" "した")
    ("tsu" "つ" "ち" "た" "て" "と" "って" "った")
    ("nu"  "ぬ" "に" "な" "ね" "の" "んで" "んだ")
    ("bu"  "ぶ" "び" "ば" "べ" "ぼ" "んで" "んだ")
    ("mu"  "む" "み" "ま" "め" "も" "んで" "んだ")
    ("ru"  "る" "り" "ら" "れ" "ろ" "って" "った"))
  "Godan class -> (ENDING I-ROW A-ROW E-ROW O-ROW TE TA).")

(defun ffime-conjugation--same (suffixes)
  "Return SUFFIXES as (READING . PHRASE) pairs with both parts equal."
  (mapcar (lambda (suffix) (cons suffix suffix)) suffixes))

(defun ffime-conjugation--godan-suffixes (row)
  "Return the suffixes, one per verb form, of the godan table ROW."
  (pcase-let ((`(,_ ,_ ,i-row ,a-row ,e-row ,o-row ,te ,ta) row))
    (list (concat i-row "ます") (concat a-row "ない") ta te
          (concat e-row "る") (concat a-row "れる") (concat a-row "せる")
          (concat o-row "う") (concat e-row "ば") (concat ta "ら") e-row
          (concat i-row "ました") (concat i-row "ません") (concat i-row "ませんでした")
          (concat i-row "ましょう") (concat a-row "なかった") (concat a-row "なくて")
          (concat a-row "せられる") (concat i-row "たい"))))

(defun ffime-conjugation--verb-rule (class)
  "Return the first four elements of a rule for the verb CLASS, or nil."
  (cond
   ((equal class "verb-ichidan")
    (list 1 1 "る"
          (ffime-conjugation--same
           '("ます" "ない" "た" "て" "られる" "られる" "させる" "よう" "れば" "たら" "ろ"
             "ました" "ません" "ませんでした" "ましょう" "なかった" "なくて"
             "させられる" "たい"))))
   ((equal class "verb-suru")
    (list 2 2 "する"
          (ffime-conjugation--same
           '("します" "しない" "した" "して" "できる" "される" "させる" "しよう"
             "すれば" "したら" "しろ"
             "しました" "しません" "しませんでした" "しましょう" "しなかった"
             "しなくて" "させられる" "したい"))))
   ((equal class "verb-kuru")
    ;; The reading changes (き こ く), the kanji stays.
    (list 2 1 "くる"
          (cl-mapcar #'cons
                     '("きます" "こない" "きた" "きて" "こられる" "こられる" "こさせる"
                       "こよう" "くれば" "きたら" "こい"
                       "きました" "きません" "きませんでした" "きましょう"
                       "こなかった" "こなくて" "こさせられる" "きたい")
                     '("ます" "ない" "た" "て" "られる" "られる" "させる" "よう"
                       "れば" "たら" "い"
                       "ました" "ません" "ませんでした" "ましょう" "なかった" "なくて"
                       "させられる" "たい"))))
   ((string-prefix-p "verb-godan-" class)
    (when-let* ((row (assoc (substring class (length "verb-godan-"))
                            ffime-conjugation--godan)))
      (list 1 1 (nth 1 row)
            (ffime-conjugation--same (ffime-conjugation--godan-suffixes row)))))))

(defun ffime-conjugation--rule (class)
  "Return (STRIP-READING STRIP-PHRASE ENDING SUFFIXES FORMS) for CLASS or nil.
SUFFIXES is a list of (READING-SUFFIX . PHRASE-SUFFIX), one per form name."
  (let ((rule (ffime-conjugation--verb-rule class)))
    (cond
     (rule (append rule (list ffime-conjugation--verb-forms)))
     ((equal class "adj-i")
      (list 1 1 "い"
            (ffime-conjugation--same
             '("くない" "かった" "くて" "く" "ければ" "かったら" "くなかった"))
            ffime-conjugation--adjective-forms))
     ;; いい: the stem of every form but the dictionary form is よ.
     ((equal class "adj-ii")
      (list 2 2 "いい"
            (ffime-conjugation--same
             '("よくない" "よかった" "よくて" "よく" "よければ" "よかったら"
               "よくなかった"))
            ffime-conjugation--adjective-forms)))))

;;; Transcription of generated forms
;; The stem keeps the transcription of the dictionary row (macrons and all);
;; only the kana suffix is turned into Hepburn here.

(defconst ffime-conjugation--hepburn
  '(("あ" . "a") ("い" . "i") ("う" . "u") ("え" . "e") ("お" . "o")
    ("か" . "ka") ("き" . "ki") ("く" . "ku") ("け" . "ke") ("こ" . "ko")
    ("が" . "ga") ("ぎ" . "gi") ("ぐ" . "gu") ("げ" . "ge") ("ご" . "go")
    ("さ" . "sa") ("し" . "shi") ("す" . "su") ("せ" . "se") ("そ" . "so")
    ("ざ" . "za") ("じ" . "ji") ("ず" . "zu") ("ぜ" . "ze") ("ぞ" . "zo")
    ("た" . "ta") ("ち" . "chi") ("つ" . "tsu") ("て" . "te") ("と" . "to")
    ("だ" . "da") ("で" . "de") ("ど" . "do")
    ("な" . "na") ("に" . "ni") ("ぬ" . "nu") ("ね" . "ne") ("の" . "no")
    ("は" . "ha") ("ひ" . "hi") ("ふ" . "fu") ("へ" . "he") ("ほ" . "ho")
    ("ば" . "ba") ("び" . "bi") ("ぶ" . "bu") ("べ" . "be") ("ぼ" . "bo")
    ("ま" . "ma") ("み" . "mi") ("む" . "mu") ("め" . "me") ("も" . "mo")
    ("や" . "ya") ("ゆ" . "yu") ("よ" . "yo")
    ("ら" . "ra") ("り" . "ri") ("る" . "ru") ("れ" . "re") ("ろ" . "ro")
    ("わ" . "wa") ("を" . "o") ("ん" . "n"))
  "Hiragana -> Hepburn for the kana that occur in generated suffixes.")

(defun ffime-conjugation--romaji (kana)
  "Return the Hepburn spelling of the hiragana string KANA, or nil if unknown.
Handles the small ゃゅょ, doubling by っ and long ō (おう)."
  (let ((i 0) (n (length kana)) (out "") (double nil) (ok t))
    (while (and ok (< i n))
      (let* ((char (string (aref kana i)))
             (small (and (< (1+ i) n) (assoc (string (aref kana (1+ i)))
                                             '(("ゃ" . "a") ("ゅ" . "u") ("ょ" . "o")))))
             (romaji (cdr (assoc char ffime-conjugation--hepburn))))
        (cond
         ((equal char "っ") (setq double t) (cl-incf i))
         ((null romaji) (setq ok nil))
         (t
          (when small
            (setq romaji (concat (pcase char ("し" "sh") ("ち" "ch") ("じ" "j")
                                   (_ (substring romaji 0 -1) ))
                                 (if (member char '("し" "ち" "じ")) "" "y")
                                 (cdr small)))
            (cl-incf i))
          (when double
            (setq romaji (concat (if (string-prefix-p "ch" romaji) "t" (substring romaji 0 1))
                                 romaji)
                  double nil))
          (setq out (concat out romaji))
          (cl-incf i)))))
    (and ok (not double)
         (replace-regexp-in-string "ou" "ō" out))))

(defun ffime-conjugation--transcription (entry ending reading-suffix)
  "Return the transcription of ENTRY's form with READING-SUFFIX in place of ENDING.
nil when ENTRY has none or it does not end in the romaji of ENDING."
  (when-let* ((base (ffime-entry-transcription entry))
              (ending-romaji (ffime-conjugation--romaji ending))
              ((string-suffix-p ending-romaji base))
              (suffix-romaji (ffime-conjugation--romaji reading-suffix)))
    (concat (substring base 0 (- (length base) (length ending-romaji))) suffix-romaji)))

(defun ffime-conjugation-forms (entry &optional only)
  "Return the conjugated forms of the verb or i-adjective ENTRY.
The result is a list of entries.  With ONLY, a list of form names, just those.
Return nil when ENTRY is not marked."
  (let* ((class (plist-get (ffime-entry-metadata entry) :pos))
         (rule (and class (ffime-conjugation--rule class))))
    (when rule
      (pcase-let* ((`(,strip-reading ,strip-phrase ,ending ,suffixes ,forms) rule)
                   (reading (ffime-entry-code entry))
                   (phrase (ffime-entry-phrase entry)))
        ;; いい compounds written with 良い (格好良い, かっこ良い): the reading
        ;; still has よ, the phrase keeps its 良.
        (when (and (equal class "adj-ii") (not (string-suffix-p "いい" phrase))
                   (string-suffix-p "い" phrase))
          (setq strip-phrase 1
                suffixes (mapcar (lambda (pair)
                                   (cons (car pair) (string-remove-prefix "よ" (cdr pair))))
                                 suffixes)))
        (unless (and (string-suffix-p ending reading)
                     (string-suffix-p (substring ending -1) phrase))
          (error "%s (%s) is marked %s, which needs a reading ending in %s"
                 phrase reading class ending))
        (cl-loop for (reading-suffix . phrase-suffix) in suffixes
                 for form in forms
                 when (or (null only) (member form only))
                 collect (make-ffime-entry
                          :code (concat (substring reading 0 (- (length reading) strip-reading))
                                        reading-suffix)
                          :phrase (concat (substring phrase 0 (- (length phrase) strip-phrase))
                                          phrase-suffix)
                          :transcription (ffime-conjugation--transcription
                                          entry ending reading-suffix)
                          :language (ffime-entry-language entry)
                          :frequency (ffime-entry-frequency entry)
                          :annotation (format "%s: %s" phrase form)
                          :metadata (list :pos "verb-form" :form form :base phrase)))))))

(defconst ffime-conjugation--derived-classes
  '(("potential" . "verb-ichidan") ("passive" . "verb-ichidan")
    ("causative" . "verb-ichidan") ("causative-passive" . "verb-ichidan")
    ("desire" . "adj-i"))
  "Form name -> the class the generated form itself has.
食べられる is an ichidan verb (食べられます ...), 食べたい an i-adjective (食べたかった ...).
Only one level is derived.")

(defconst ffime-conjugation--derived-verb-forms
  '("polite" "negative" "past" "te" "polite-past" "polite-negative"
    "polite-negative-past" "negative-past")
  "The forms generated for a derived verb (食べられます, 食べさせられなかった).
The rarer ones (volitional, conditional ...) of a derived verb are left out:
every form is an entry, and a derived verb would multiply a big dictionary.")

(defconst ffime-conjugation-derived-minimum-frequency 500
  "Only words at least this frequent get the forms of their derived forms.
食べさせられました and 食べたくなかった are rarer than the forms of 食べる, and
every form is an entry: this keeps a dictionary of thousands of verbs loading
in seconds.  Rarer words still get their own forms.")

(defun ffime-conjugation--derived-forms (form)
  "Return the forms of the generated FORM entry when it is a verb or adjective."
  (when-let* ((class (cdr (assoc (plist-get (ffime-entry-metadata form) :form)
                                 ffime-conjugation--derived-classes))))
    (ffime-conjugation-forms
     (make-ffime-entry :code (ffime-entry-code form) :phrase (ffime-entry-phrase form)
                       :transcription (ffime-entry-transcription form)
                       :language (ffime-entry-language form)
                       :frequency (ffime-entry-frequency form)
                       :metadata (list :pos class))
     (and (equal class "verb-ichidan") ffime-conjugation--derived-verb-forms))))

(defun ffime-conjugation-expand (dictionary)
  "Add the forms of every marked verb or adjective in DICTIONARY.
Return DICTIONARY."
  (let ((verbs nil))
    (maphash (lambda (_code entries)
               (dolist (entry entries)
                 (when (ffime-conjugation--rule (plist-get (ffime-entry-metadata entry) :pos))
                   (push entry verbs))))
             (ffime-dictionary-index dictionary))
    (dolist (verb verbs dictionary)
      ;; 食べられる is both potential and passive: derive it once.
      (let ((seen (make-hash-table :test #'equal))
            (derive (>= (or (ffime-entry-frequency verb) 0)
                        ffime-conjugation-derived-minimum-frequency)))
        (dolist (form (ffime-conjugation-forms verb))
          (ffime-dictionary-add dictionary form t)
          (unless (or (not derive)
                      (gethash (cons (ffime-entry-code form) (ffime-entry-phrase form)) seen))
            (puthash (cons (ffime-entry-code form) (ffime-entry-phrase form)) t seen)
            (dolist (derived (ffime-conjugation--derived-forms form))
              (ffime-dictionary-add dictionary derived t))))))))

(provide 'ffime-engine-conjugation)
;;; ffime-engine-conjugation.el ends here
