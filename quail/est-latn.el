;;; -*- lexical-binding: t; -*-

(require 'quail)

(quail-define-package
  "est-latn" "UTF-8" "est<" t
  "Estonian input method."
  nil t nil nil nil nil nil nil nil nil t)

(quail-define-rules
("S`" "Š")
("s`" "š")
("Z`" "Ž")
("z`" "ž")
("O``" "Õ")
("o``" "õ")
("A`" "Ä")
("a`" "ä")
("O`" "Ö")
("o`" "ö")
("U`" "Ü")
("u`" "ü")
)

(provide 'est-latn)
