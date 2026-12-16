;;; ffime-method-egy-egyp.el --- Egyptian hieroglyphs  -*- lexical-binding: t; -*-

(require 'ffime-method-signs)

(ffime-signs-register "egy-egyp" 'egy
                      "Egyptian hieroglyphs: type a Gardiner code (A1, aa1, G43), pick the sign."
                      "egy-egyp.tsv")

(provide 'ffime-method-egy-egyp)
;;; ffime-method-egy-egyp.el ends here
