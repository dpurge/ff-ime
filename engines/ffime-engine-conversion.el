;;; ffime-engine-conversion.el --- Composer: parser + converter + candidates  -*- lexical-binding: t; -*-

;; Glues three independent parts into a composer for dictionary-based methods
;; (Chinese now; kana-to-kanji and sign lookup later):
;;   parser    keys string -> (SLOTS . PENDING) or nil     (e.g. Shuangpin)
;;   converter SLOTS -> candidates                          (a dictionary)
;;   candidate list with paging
;; Punctuation: keys of the `punctuation' dictionary are inserted at once when
;; they have one entry; with several entries they wait for the next key.
;; Keys while composing: `select-keys' (digits 1-9 by default) pick a
;; candidate on the page — the key at the last position picks the page-size'th
;; candidate, so "1234567890" with page-size 10 lets 0 pick the tenth — SPC
;; picks the first, DEL edits, RET commits the typed letters (or what `finish-function' returns).

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-composer)
(require 'ffime-converter)
(require 'ffime-candidates)
(require 'ffime-learning)

(cl-defstruct ffime-conversion-composer
  parser              ; function: keys string -> (SLOTS . PENDING), or nil
  converter           ; object for `ffime-convert'
  key-chars           ; characters that belong to the method, as a string
  (page-size 5)
  (select-keys "123456789") ; keys that pick candidate 1, 2, 3 ... of the page;
                            ; a trailing "0" lets 0 pick candidate 10
  (show-labels nil)   ; show each candidate's annotation or code in the list
  (top-up nil)        ; a key that continues no code commits the first candidate
  (punctuation nil)   ; dictionary: punctuation key -> text, candidates if several
  (punctuation-key nil) ; the punctuation key waiting for its candidate to be picked
  (separator " ")     ; between units in the preedit; "" for kana
  (render-token #'ffime-token-text) ; token -> text shown in the preedit
  (finish-function nil) ; composer -> text committed by RET; nil: the typed keys
  (script-function nil) ; (composer script) -> the typed text in SCRIPT, or nil
  (learning nil)      ; `ffime-learning' table: picked candidates move to the front
  (keys "")           ; everything typed so far
  (slots nil)         ; derived from KEYS by the parser
  (pending nil)
  (candidates nil))   ; `ffime-candidate-list' or nil

(defun ffime-conversion--refresh (composer)
  "Re-derive slots, pending initial and candidates from the typed keys."
  (let ((parsed (funcall (ffime-conversion-composer-parser composer)
                         (ffime-conversion-composer-keys composer))))
    (setf (ffime-conversion-composer-slots composer) (car parsed)
          (ffime-conversion-composer-pending composer) (cdr parsed)
          (ffime-conversion-composer-candidates composer)
          (when (and (car parsed) (null (cdr parsed)))
            (when-let* ((items (ffime-convert
                                (ffime-conversion-composer-converter composer)
                                (car parsed))))
              (make-ffime-candidate-list
               :items (if-let* ((learning (ffime-conversion-composer-learning composer)))
                          (ffime-learning-rerank
                           learning (ffime-conversion--code composer) items)
                        items)
               :page-size (ffime-conversion-composer-page-size composer)))))))

(defun ffime-conversion--code (composer)
  "Return the reading of the typed keys: the syllables or characters joined."
  (mapconcat (lambda (slot) (ffime-token-text (car slot)))
             (ffime-conversion-composer-slots composer) " "))

(defun ffime-conversion--commit (composer candidate)
  "Reset COMPOSER and return the phrase of CANDIDATE, counting it as a pick."
  (when-let* ((learning (ffime-conversion-composer-learning composer)))
    (ffime-learning-record learning (ffime-conversion--code composer)
                           (ffime-candidate-phrase candidate)))
  (ffime-compose-reset composer)
  (ffime-candidate-phrase candidate))

(defun ffime-conversion--select (composer number)
  "Commit candidate NUMBER of the current page; nil when there is none."
  (when-let* ((candidates (ffime-conversion-composer-candidates composer))
              (candidate (ffime-candidate-list-nth-on-page candidates number)))
    (ffime-conversion--commit composer candidate)))

(defun ffime-conversion--best-or-raw (composer)
  "Return the first candidate's phrase, or the typed letters when there is none."
  (or (ffime-conversion--select composer 1)
      (ffime-compose-finish composer)))

(defun ffime-conversion--punctuation-entries (composer key)
  "Return the punctuation entries for KEY, or nil."
  (when-let* ((dictionary (ffime-conversion-composer-punctuation composer)))
    (ffime-dictionary-exact dictionary (list (string key)))))

(defun ffime-conversion--other-key (composer key)
  "Handle KEY, which is not a key of the method: punctuation or the key itself.
What was typed before is committed first.  A punctuation key with several
candidates waits for the next key to pick one."
  (let ((text (ffime-conversion--best-or-raw composer))
        (entries (ffime-conversion--punctuation-entries composer key)))
    (cond
     ((null entries) (concat text (string key)))
     ((null (cdr entries))
      (concat text (ffime-entry-phrase (car entries))))
     (t
      (setf (ffime-conversion-composer-punctuation-key composer) (string key)
            (ffime-conversion-composer-candidates composer)
            (make-ffime-candidate-list
             :items (ffime-candidates-from-entries entries)
             :page-size (ffime-conversion-composer-page-size composer)))
      text))))

(defun ffime-conversion--punctuation-step (composer key)
  "Handle KEY while a punctuation key waits for its candidate to be picked."
  (let ((select-keys (ffime-conversion-composer-select-keys composer)))
    (cond
     ((seq-position select-keys key)
      (ffime-conversion--select composer (1+ (seq-position select-keys key))))
     ((eq key ?\s) (ffime-conversion--select composer 1))
     (t (concat (ffime-conversion--select composer 1)
                (ffime-compose-key composer key))))))

(cl-defmethod ffime-compose-key ((c ffime-conversion-composer) key)
  (let ((candidates (ffime-conversion-composer-candidates c))
        (keys (ffime-conversion-composer-keys c)))
    (cond
     ((ffime-conversion-composer-punctuation-key c)
      (ffime-conversion--punctuation-step c key))
     ((and candidates (seq-position (ffime-conversion-composer-select-keys c) key))
      (ffime-conversion--select
       c (1+ (seq-position (ffime-conversion-composer-select-keys c) key))))
     ((and candidates (eq key ?\s))
      (ffime-conversion--select c 1))
     ((seq-contains-p (ffime-conversion-composer-key-chars c) key)
      (let ((new-keys (concat keys (string key))))
        (cond
         ((funcall (ffime-conversion-composer-parser c) new-keys)
          (let ((previous-code (ffime-conversion--code c)))
            (setf (ffime-conversion-composer-keys c) new-keys)
            (ffime-conversion--refresh c)
            (when (and candidates (null (ffime-conversion-composer-candidates c))
                       (ffime-conversion-composer-top-up c))
              ;; The key starts the next code; what was typed before is committed.
              (let ((text (ffime-candidate-phrase
                           (ffime-candidate-list-nth-on-page candidates 1))))
                (when-let* ((learning (ffime-conversion-composer-learning c)))
                  (ffime-learning-record learning previous-code text))
                (setf (ffime-conversion-composer-keys c) (string key))
                (ffime-conversion--refresh c)
                text))))
         ;; Not a valid first key: punctuation, or just the character.
         ((string-empty-p keys) (ffime-conversion--other-key c key))
         ;; Impossible continuation: punctuation after a finished syllable
         ;; (ni;), otherwise ignored.
         ((ffime-conversion--punctuation-entries c key)
          (ffime-conversion--other-key c key))
         (t nil))))
     ;; Anything else (punctuation, digits with no candidates ...).
     (t (ffime-conversion--other-key c key)))))

(cl-defmethod ffime-compose-page ((c ffime-conversion-composer) direction)
  (when-let* ((candidates (ffime-conversion-composer-candidates c))
              ((> (ffime-candidate-list-page-count candidates) 1)))
    (if (eq direction 'next)
        (ffime-candidate-list-next-page candidates)
      (ffime-candidate-list-previous-page candidates))
    t))

(cl-defmethod ffime-compose-script ((c ffime-conversion-composer) script)
  (when-let* ((function (ffime-conversion-composer-script-function c))
              ((not (ffime-conversion-composer-punctuation-key c)))
              (text (funcall function c script)))
    (ffime-compose-reset c)
    text))

(cl-defmethod ffime-compose-backspace ((c ffime-conversion-composer))
  (let ((keys (ffime-conversion-composer-keys c)))
    (cond
     ((ffime-conversion-composer-punctuation-key c)
      (ffime-compose-reset c)
      t)
     ((not (string-empty-p keys))
      (setf (ffime-conversion-composer-keys c) (substring keys 0 -1))
      (ffime-conversion--refresh c)
      t))))

(cl-defmethod ffime-compose-preedit ((c ffime-conversion-composer))
  (or (ffime-conversion-composer-punctuation-key c)
      (ffime-conversion--syllable-preedit c)))

(defun ffime-conversion--syllable-preedit (c)
  (let ((syllables (mapcar (lambda (slot)
                             (funcall (ffime-conversion-composer-render-token c)
                                      (car slot)))
                           (ffime-conversion-composer-slots c)))
        (pending (ffime-conversion-composer-pending c)))
    (string-join (append syllables (and pending (list pending)))
                 (ffime-conversion-composer-separator c))))

(cl-defmethod ffime-compose-status ((c ffime-conversion-composer))
  (if-let* ((candidates (ffime-conversion-composer-candidates c)))
      (ffime-candidate-list-format
       candidates (ffime-conversion-composer-show-labels c))
    ""))

(cl-defmethod ffime-compose-finish ((c ffime-conversion-composer))
  (prog1 (if (ffime-conversion-composer-punctuation-key c)
             (ffime-candidate-phrase
              (ffime-candidate-list-nth-on-page
               (ffime-conversion-composer-candidates c) 1))
           (if-let* ((function (ffime-conversion-composer-finish-function c)))
               (funcall function c)
           (ffime-conversion-composer-keys c)))
    (ffime-compose-reset c)))

(cl-defmethod ffime-compose-reset ((c ffime-conversion-composer))
  (setf (ffime-conversion-composer-keys c) ""
        (ffime-conversion-composer-punctuation-key c) nil)
  (ffime-conversion--refresh c))

(cl-defmethod ffime-compose-attach-learning ((c ffime-conversion-composer) method)
  (setf (ffime-conversion-composer-learning c) (ffime-learning-for method)))

(defun ffime-conversion-parse-characters (keys)
  "Parse KEYS as one slot per character, lower case: for codes typed as they are."
  (cons (mapcar (lambda (char)
                  (list (make-ffime-token :text (string (downcase char)) :type 'code)))
                keys)
        nil))

(provide 'ffime-engine-conversion)
;;; ffime-engine-conversion.el ends here
