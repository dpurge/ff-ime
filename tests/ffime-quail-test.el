;;; ffime-quail-test.el --- Copied Quail methods  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(ert-deftest ffime-quail-every-file-has-a-row ()
  (let ((libraries (mapcar #'car ffime-quail-methods)))
    (dolist (file (directory-files ffime-quail--directory nil "\\.el\\'"))
      (let ((library (file-name-sans-extension file)))
        (should (member library libraries))))))

(ert-deftest ffime-quail-every-method-activates ()
  (dolist (row ffime-quail-methods)
    (with-temp-buffer
      (activate-input-method (car row))
      (should (equal current-input-method (car row)))
      (deactivate-input-method))))

(ert-deftest ffime-quail-transliterates ()
  (with-temp-buffer
    (activate-input-method "rus-cyrl")
    (with-timeout (5 (ert-fail "Quail waited for more keys"))
      (should (equal (quail-input-method ?a) (list ?а))))))

(ert-deftest ffime-quail-package-name-matches-file-name ()
  (dolist (row ffime-quail-methods)
    (with-temp-buffer
      (activate-input-method (car row))
      (should (assoc (car row) quail-package-alist)))))

(provide 'ffime-quail-test)
;;; ffime-quail-test.el ends here
