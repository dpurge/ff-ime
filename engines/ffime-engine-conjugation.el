;;; ffime-engine-conjugation.el --- Japanese verb forms as dictionary entries  -*- lexical-binding: t; -*-

;; A verb is marked in the dictionary's metadata column with its class:
;;   pos=verb-ichidan                       食べる 見る
;;   pos=verb-godan-u/ku/gu/su/tsu/nu/bu/mu/ru   by the last kana of the verb
;;   pos=verb-godan-iku                     行く (て-form いって, not いいて)
;;   pos=verb-suru                          する, and 勉強する style verbs
;;   pos=verb-kuru                          来る
;;   pos=adj-i                              大きい: 大きくない 大きかった 大きくて 大きく
;;   pos=adj-ii                             いい (kana spelling only): よくない ...
;;                                          write 良い as a row of its own, pos=adj-i
;; Verb forms: polite negative past te potential passive causative volitional
;; conditional (ば) tara (たら) imperative.
;; `ffime-conjugation-expand' adds the polite, negative, past and te forms of
;; every such verb (and i-adjective) to the dictionary as ordinary entries, so lookup and
;; segmentation need no knowledge of grammar: たべます is just a word.
;;
;; Each form is a rule: a reading suffix and a phrase suffix put after the
;; verb's stem (the verb without its last kana).  For kana endings the two
;; suffixes are the same; only 来る differs (き / こ in the reading, 来 stays).

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-dictionary)

(defconst ffime-conjugation--verb-forms
  '("polite" "negative" "past" "te" "potential" "passive" "causative"
    "volitional" "conditional" "tara" "imperative")
  "Verb form names, in the order of the verb suffix lists below.
conditional is the ば form (食べれば), tara the たら form (食べたら).")

(defconst ffime-conjugation--adjective-forms '("negative" "past" "te" "adverb")
  "I-adjective form names: 大きくない, 大きかった, 大きくて, 大きく.")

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
          (concat o-row "う") (concat e-row "ば") (concat ta "ら") e-row)))

(defun ffime-conjugation--verb-rule (class)
  "Return the first four elements of a rule for the verb CLASS, or nil."
  (cond
   ((equal class "verb-ichidan")
    (list 1 1 "る"
          (ffime-conjugation--same
           '("ます" "ない" "た" "て" "られる" "られる" "させる" "よう" "れば" "たら" "ろ"))))
   ((equal class "verb-suru")
    (list 2 2 "する"
          (ffime-conjugation--same
           '("します" "しない" "した" "して" "できる" "される" "させる" "しよう"
             "すれば" "したら" "しろ"))))
   ((equal class "verb-kuru")
    ;; The reading changes (き こ く), the kanji stays.
    (list 2 1 "くる"
          (cl-mapcar #'cons
                     '("きます" "こない" "きた" "きて" "こられる" "こられる" "こさせる"
                       "こよう" "くれば" "きたら" "こい")
                     '("ます" "ない" "た" "て" "られる" "られる" "させる" "よう"
                       "れば" "たら" "い"))))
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
            (ffime-conjugation--same '("くない" "かった" "くて" "く"))
            ffime-conjugation--adjective-forms))
     ;; いい: the stem of every form but the dictionary form is よ.
     ((equal class "adj-ii")
      (list 2 2 "いい"
            (ffime-conjugation--same '("よくない" "よかった" "よくて" "よく"))
            ffime-conjugation--adjective-forms)))))

(defun ffime-conjugation-forms (entry)
  "Return the conjugated forms of the verb or i-adjective ENTRY.
The result is a list of entries.
Return nil when ENTRY is not marked."
  (let* ((class (plist-get (ffime-entry-metadata entry) :pos))
         (rule (and class (ffime-conjugation--rule class))))
    (when rule
      (pcase-let* ((`(,strip-reading ,strip-phrase ,ending ,suffixes ,forms) rule)
                   (reading (ffime-entry-code entry))
                   (phrase (ffime-entry-phrase entry)))
        (unless (and (string-suffix-p ending reading)
                     (string-suffix-p (if (equal class "adj-ii") ending (substring ending -1))
                                         phrase))
          (error "%s (%s) is marked %s, which needs a reading ending in %s"
                 phrase reading class ending))
        (cl-loop for (reading-suffix . phrase-suffix) in suffixes
                 for form in forms
                 collect (make-ffime-entry
                          :code (concat (substring reading 0 (- (length reading) strip-reading))
                                        reading-suffix)
                          :phrase (concat (substring phrase 0 (- (length phrase) strip-phrase))
                                          phrase-suffix)
                          :language (ffime-entry-language entry)
                          :frequency (ffime-entry-frequency entry)
                          :annotation (format "%s: %s" phrase form)
                          :metadata (list :pos "verb-form" :form form :base phrase)))))))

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
      (dolist (form (ffime-conjugation-forms verb))
        (ffime-dictionary-add dictionary form)))))

(provide 'ffime-engine-conjugation)
;;; ffime-engine-conjugation.el ends here
