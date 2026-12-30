;;; -*- lexical-binding: t; -*-

(require 'quail)

(quail-define-package
  "fas-latn" "UTF-8" "fas<" t
  "Persian transcription input method."
  nil t nil nil nil nil nil nil nil nil t)

(quail-define-rules
 ("Aa" "Â")
 ("aa" "â")
 ("Aa`" "Ấ")
 ("aa`" "ấ")
 ("A`" "Á")
 ("a`" "á")
 ("E`" "É")
 ("e`" "é")
 ("U`" "Ú")
 ("u`" "ú")
 ("I`" "Í")
 ("i`" "í")
 ("'" "‘")
 ;("" "‘")
 ;("" "")
 ;("" "")
 ("G`" "Ğ")
 ("g`" "ğ")
 ("C`" "Č")
 ("c`" "č")
 ("S`" "Š")
 ("s`" "š")
 ("Z`" "Ž")
 ("z`" "‌ž"))

(provide 'fas-latn)
