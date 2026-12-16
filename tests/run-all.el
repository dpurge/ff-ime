;;; run-all.el --- Load every tests/*-test.el  -*- lexical-binding: t; -*-
;; Tests must never write the user's learned-picks files.
(defvar ffime-learning-directory (make-temp-file "ffime-test-learning" t))
(dolist (file (directory-files (file-name-directory load-file-name) t "-test\\.el\\'"))
  (load file nil t))
