;;; phraseforge-ime.el --- PhraseForge input methods  -*- lexical-binding: t; -*-

;; Public entry point.  Load this file, then use `set-input-method'
;; (C-\) and pick one of the "ffime-*" methods.

;; This file finds its own subdirectories, so one load-path entry (the directory
;; of this file, or the symlink ~/.emacs.d/ffime made by `task install') is enough.
(let ((root (file-name-directory (file-truename (or load-file-name buffer-file-name)))))
  (dolist (directory (list root (expand-file-name "engines" root)
                           (expand-file-name "methods" root)))
    (add-to-list 'load-path directory)))

(require 'ffime-core)
(require 'ffime-quail)
(require 'ffime-method-toy)
(require 'ffime-method-kor-kore)
(require 'ffime-method-kor-kore-kbd)
(require 'ffime-method-hin-deva)
(require 'ffime-method-jpn-jpan)
(require 'ffime-method-sux-xsux)
(require 'ffime-method-egy-egyp)
(require 'ffime-method-cmn-hans)
(require 'ffime-method-cmn-hant)
(require 'ffime-method-cmn-hans-wubi)

(provide 'phraseforge-ime)
;;; phraseforge-ime.el ends here
