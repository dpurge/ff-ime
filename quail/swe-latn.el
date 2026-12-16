;;; -*- lexical-binding: t; -*-

(require 'quail)

(quail-define-package
  "swe-latn" "UTF-8" "swe<" t
  "Swedish input method."
  nil t nil nil nil nil nil nil nil nil t)

(quail-define-rules
("Aa" "Å")
("aa" "å")
("Ae" "Ä")
("ae" "ä")
("Oe" "Ö")
("oe" "ö")
)

(provide 'swe-latn)
