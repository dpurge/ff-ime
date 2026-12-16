;;; ffime-learning.el --- Remember which candidates you pick  -*- lexical-binding: t; -*-

;; A learning table counts how often a phrase was picked for a code, and when.
;; Candidates you picked move to the front of the list, ordered by
;;     dictionary score + `ffime-learning-weight' * picks
;; (the last pick breaks ties).  The rest keep their order.  The code is the
;; reading the composer derived from your keys (ni hao, にほんご), not the
;; keys, so a different key scheme for the same reading shares the picks.
;;
;; One table per method, kept in a plain TSV file you can read, edit or delete:
;;     <ffime-learning-directory>/<method>-learned.tsv
;;     code <TAB> phrase <TAB> picks <TAB> last-pick (seconds since 1970)
;; The tables are written when an input method is switched off and when Emacs
;; exits.  List a method in `ffime-learning-disabled-methods' to turn learning
;; off for it.

(require 'cl-lib)
(require 'subr-x)

(defvar ffime-learning-directory (locate-user-emacs-file "ffime-data/learned/")
  "Directory of the learned-picks files, one per method.\nNot under ~/.emacs.d/ffime: that is a symlink into the repository.")

(defvar ffime-learning-disabled-methods nil
  "Method ids that do not learn, for example (\"cmn-hans-wubi\").")

(defvar ffime-learning-weight 500
  "Score added to a candidate for each time you picked it for the code.
Dictionary frequencies in the samples are up to 1000, so two picks beat them.")

(cl-defstruct ffime-learning
  file                                              ; TSV file, or nil
  (table (make-hash-table :test #'equal))           ; "code\tphrase" -> (PICKS . TIME)
  (dirty nil))

(defvar ffime-learning--by-method (make-hash-table :test #'equal)
  "Method id -> `ffime-learning'.")

(defun ffime-learning--key (code phrase)
  (concat code "\t" phrase))

(defun ffime-learning-load (file)
  "Return a learning table read from FILE (which may not exist yet)."
  (let ((learning (make-ffime-learning :file file)))
    (when (file-readable-p file)
      (with-temp-buffer
        (let ((coding-system-for-read 'utf-8))
          (insert-file-contents file))
        (dolist (line (split-string (buffer-string) "\n" t))
          (unless (string-prefix-p "#" line)
            (let ((fields (split-string line "\t")))
              (when (>= (length fields) 3)
                (puthash (ffime-learning--key (nth 0 fields) (nth 1 fields))
                         (cons (string-to-number (nth 2 fields))
                               (string-to-number (or (nth 3 fields) "0")))
                         (ffime-learning-table learning))))))))
    learning))

(defun ffime-learning-save (learning)
  "Write LEARNING to its file when it changed."
  (when (and (ffime-learning-dirty learning) (ffime-learning-file learning))
    (make-directory (file-name-directory (ffime-learning-file learning)) t)
    (let ((lines nil))
      (maphash (lambda (key value)
                 (push (format "%s\t%d\t%d" key (car value) (cdr value)) lines))
               (ffime-learning-table learning))
      (let ((coding-system-for-write 'utf-8))
        (with-temp-file (ffime-learning-file learning)
          (insert "# Picks learned by ffime: code, phrase, picks, last pick (seconds).\n"
                  "# Edit or delete lines freely.\n"
                  (string-join (sort lines #'string<) "\n") "\n"))))
    (setf (ffime-learning-dirty learning) nil)))

(defun ffime-learning-for (method)
  "Return the shared learning table of the METHOD id, or nil when it is disabled."
  (unless (member method ffime-learning-disabled-methods)
    (or (gethash method ffime-learning--by-method)
        (puthash method
                 (ffime-learning-load
                  (expand-file-name (concat method "-learned.tsv")
                                    ffime-learning-directory))
                 ffime-learning--by-method))))

(defun ffime-learning-save-all ()
  "Write every learning table that changed."
  (maphash (lambda (_method learning) (ffime-learning-save learning))
           ffime-learning--by-method))

(defun ffime-learning-record (learning code phrase)
  "Count one pick of PHRASE for CODE in LEARNING."
  (unless (string-empty-p code)
    (let* ((key (ffime-learning--key code phrase))
           (old (gethash key (ffime-learning-table learning))))
      (puthash key (cons (1+ (if old (car old) 0)) (floor (float-time)))
               (ffime-learning-table learning))
      (setf (ffime-learning-dirty learning) t))))

(defun ffime-learning--value (learning code candidate)
  "Return (VALUE . TIME) for CANDIDATE under CODE, or nil when never picked."
  (when-let* ((hit (gethash (ffime-learning--key code (ffime-candidate-phrase candidate))
                            (ffime-learning-table learning))))
    (cons (+ (or (ffime-candidate-score candidate) 0)
             (* ffime-learning-weight (car hit)))
          (cdr hit))))

(defun ffime-learning-rerank (learning code candidates)
  "Return CANDIDATES with the ones picked before for CODE first."
  (let ((learned nil) (rest nil))
    (dolist (candidate candidates)
      (if-let* ((value (ffime-learning--value learning code candidate)))
          (push (cons value candidate) learned)
        (push candidate rest)))
    (append (mapcar #'cdr
                    (sort (nreverse learned)
                          (lambda (a b)
                            (or (> (caar a) (caar b))
                                (and (= (caar a) (caar b)) (> (cdar a) (cdar b)))))))
            (nreverse rest))))

(add-hook 'kill-emacs-hook #'ffime-learning-save-all)
(add-hook 'input-method-deactivate-hook #'ffime-learning-save-all)

(provide 'ffime-learning)
;;; ffime-learning.el ends here
