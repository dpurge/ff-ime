;;; ffime-test.el --- Tests  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

;;; Composer alone: no buffer, no keys

(ert-deftest ffime-toy-composer-basic ()
  (let ((c (make-ffime-toy-composer)))
    (should (null (ffime-compose-key c ?a)))
    (should (null (ffime-compose-key c ?b)))
    (should (equal (ffime-compose-preedit c) "ab"))
    (should (ffime-compose-backspace c))
    (should (equal (ffime-compose-preedit c) "a"))
    (should (equal (ffime-compose-finish c) "A"))
    (should (equal (ffime-compose-preedit c) ""))
    (should-not (ffime-compose-backspace c))))

(ert-deftest ffime-toy-composer-early-commit ()
  (let ((c (make-ffime-toy-composer)))
    (ffime-compose-key c ?x)
    (should (equal (ffime-compose-key c ?\;) "X"))))

;;; Engine: feed keys through the real loop

(defun ffime-test--type (first rest)
  "Call the input method with FIRST, then RET-style keys REST (a string)."
  (with-temp-buffer
    (activate-input-method "ffime-toy")
    (let ((unread-command-events (listify-key-sequence rest)))
      (prog1 (ffime-input-method first)
        (setq ffime-test--leftover unread-command-events)))))

(defvar ffime-test--leftover nil)

(ert-deftest ffime-registered ()
  (should (assoc "ffime-toy" input-method-alist)))

(ert-deftest ffime-commit-with-return ()
  (should (equal (ffime-test--type ?a "bc\r") '(?A ?B ?C))))

(ert-deftest ffime-commit-with-space ()
  (should (equal (ffime-test--type ?a "b ") '(?A ?B))))

(ert-deftest ffime-early-commit-ends-loop ()
  (should (equal (ffime-test--type ?a "b;") '(?A ?B))))

(ert-deftest ffime-backspace-edits-preedit ()
  (should (equal (ffime-test--type ?a "bc\d\r") '(?A ?B))))

(ert-deftest ffime-backspace-to-empty-ends-quietly ()
  (should (null (ffime-test--type ?a "\d"))))

(ert-deftest ffime-cancel-discards ()
  (should (null (ffime-test--type ?a "bc\C-g"))))

(ert-deftest ffime-unknown-key-commits-and-passes-through ()
  (should (equal (ffime-test--type ?a "b\C-f") '(?A ?B)))
  (should (equal ffime-test--leftover '(?\C-f))))

(ert-deftest ffime-overlay-removed-after-session ()
  (with-temp-buffer
    (activate-input-method "ffime-toy")
    (let ((unread-command-events (listify-key-sequence "b\r")))
      (ffime-input-method ?a))
    (should-not (overlay-buffer ffime--overlay))
    (should (equal (buffer-string) ""))))

(ert-deftest ffime-deactivate-restores-buffer ()
  (with-temp-buffer
    (activate-input-method "ffime-toy")
    (deactivate-input-method)
    (should-not (eq input-method-function 'ffime-input-method))
    (should-not ffime-current-state)))

(provide 'ffime-test)
;;; ffime-test.el ends here
