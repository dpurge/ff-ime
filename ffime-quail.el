;;; ffime-quail.el --- Verbatim Quail input methods in quail/  -*- lexical-binding: t; -*-

;; The flat transliteration methods are plain Quail packages and stay that
;; way.  quail/ holds verbatim copies; this file only makes them selectable
;; with `set-input-method' (C-\\).  Each file is loaded the first time its
;; method is activated.
;;
;; To add a method: put its Quail file in quail/ and add a row below:
;;   (ID MODE-LINE-TITLE DESCRIPTION)
;; ID is `<language>-<script>' (ISO 639-3, ISO 15924); it is the first argument
;; of the file's `quail-define-package' and the file name without .el.

(require 'quail)

(defconst ffime-quail--directory
  (expand-file-name "quail/" (file-name-directory (or load-file-name buffer-file-name))))

(defconst ffime-quail-methods
  '(
    ("ara-arab" "ara<" "Arabic input method.")
    ("aze-latn" "aze<" "Azerbaijani input method.")
    ("bel-cyrl" "bel<" "Belarussian input method.")
    ("bul-cyrl" "bul<" "Bulgarian input method.")
    ("ces-latn" "ces<" "Czech input method.")
    ("chu-cyrl" "chu<" "Church Slavonic input method.")
    ("cmn-latn" "ZhPy<" "Pinyin transcription for Chinese.")
    ("cop-copt" "Cop<" "Latin transcription for Coptic.")
    ("crh-latn" "crh<" "Crimean Tatar input method.")
    ("dan-latn" "dan<" "Danish input method.")
    ("deu-latn" "deu<" "German input method.")
    ("ell-grek" "ell<" "Latin transcription for Greek.")
    ("epo-latn" "epo<" "Esperanto input method.")
    ("est-latn" "est<" "Estonian input method.")
    ("fas-arab" "fas<" "Persian input method.")
    ("fas-latn" "fas<" "Persian transcription input method.")
    ("fin-latn" "fin<" "Finnish input method.")
    ("fra-latn" "fra<" "French input method.")
    ("grc-grek" "grc<" "Latin transcription for polytonic Greek.")
    ("grc-grek-polytonic" "Grc<" "Latin transcription for polytonic Greek. ")
    ("heb-hebr" "Heb<" "Latin transcription for Hebrew. ")
    ("hin-deva-quail" "hin<" "Hindi input method.")
    ("hun-latn" "hun<" "Hungarian input method.")
    ("hye-armn" "hye<" "Armenian input method.")
    ("inc-latn" "Ind<" "Input method for Indic transliteration with postfix modifiers.")
    ("ita-latn" "ita<" "Italian input method.")
    ("kat-geor" "kat<" "Georgian input method.")
    ("kaz-cyrl" "kaz<" "Kazakh input method.")
    ("kir-cyrl" "kir<" "Kirghiz input method.")
    ("lav-latn" "lav<" "Latvian input method.")
    ("lit-latn" "lit<" "Lithuanian input method.")
    ("mnc-mong" "mnc<" "Manchu input method.")
    ("ron-latn" "ron<" "Romanian input method.")
    ("rus-cyrl" "rus<" "Russian input method.")
    ("sah-cyrl" "sah<" "Sakha input method.")
    ("sem-latn" "Sem<" "Latin transcription for semitic languages.")
    ("srp-cyrl" "srp<" "Serbian input method.")
    ("sux-latn" "sux-t<" "Sumerian input method.")
    ("sux-xsux-quail" "sux<" "Sumerian signs from a Quail table (only 2 of 326 rules still have a sign).")
    ("swe-latn" "swe<" "Swedish input method.")
    ("tat-cyrl" "tat<" "Tatar input method.")
    ("tgk-cyrl" "tgk<" "Tajik input method.")
    ("tur-latn" "tur<" "Turkish input method.")
    ("urd-arab" "urd<" "Urdu input method using a simple transliteration scheme.")
    ("uzb-latn" "uzb<" "Uzbek input method.")
    ("vie-latn" "vie<" "Vietnamese input method (VIQR).")
    ("yid-hebr" "yid<" "Yiddish input method.")
    )
  "Quail methods in quail/ as (ID TITLE DESCRIPTION).
ID is the Quail package name and also the file name without .el.")

(defun ffime-quail-register ()
  "Register every method of `ffime-quail-methods' (the files load on first use)."
  (add-to-list 'load-path ffime-quail--directory)
  (pcase-dolist (`(,id ,title ,description) ffime-quail-methods)
    (register-input-method id "UTF-8" #'quail-use-package title description id)))

(ffime-quail-register)

(provide 'ffime-quail)
;;; ffime-quail.el ends here
