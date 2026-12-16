;;; ffime-method-cmn-hans.el --- Mandarin, Simplified Han  -*- lexical-binding: t; -*-

(require 'ffime-method-cmn)

(ffime-cmn-register "cmn-hans" "Mandarin, Simplified Han, Microsoft Shuangpin."
                    "cmn-hans.tsv")

(ffime-cmn-register "cmn-hans-tone"
                    "Mandarin, Simplified Han, Shuangpin with tone digits 1-5 (5 neutral)."
                    "cmn-hans.tsv" t)

(provide 'ffime-method-cmn-hans)
;;; ffime-method-cmn-hans.el ends here
