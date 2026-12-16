;;; ffime-method-cmn-hant.el --- Mandarin, Traditional Han  -*- lexical-binding: t; -*-

(require 'ffime-method-cmn)

(ffime-cmn-register "cmn-hant" "Mandarin, Traditional Han, Microsoft Shuangpin."
                    "cmn-hant.tsv")

(ffime-cmn-register "cmn-hant-tone"
                    "Mandarin, Traditional Han, Shuangpin with tone digits 1-5 (5 neutral)."
                    "cmn-hant.tsv" t)

(provide 'ffime-method-cmn-hant)
;;; ffime-method-cmn-hant.el ends here
