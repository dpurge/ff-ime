;;; ffime-candidates.el --- Candidates, ranking, paging  -*- lexical-binding: t; -*-

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-dictionary)

(cl-defstruct ffime-candidate
  phrase transcription score annotation source metadata)

(cl-defstruct ffime-candidate-list
  (items nil)       ; candidates, best first
  (page-size 5)
  (page 0))         ; zero-based

(defun ffime-candidates-from-entries (entries)
  "Make a candidate for each dictionary entry in ENTRIES; score is frequency."
  (mapcar (lambda (entry)
            (make-ffime-candidate :phrase (ffime-entry-phrase entry)
                                  :transcription (ffime-entry-transcription entry)
                                  :score (or (ffime-entry-frequency entry) 0)
                                  :annotation (ffime-entry-annotation entry)
                                  :source entry
                                  :metadata (ffime-entry-metadata entry)))
          entries))

(defun ffime-candidates-rank (candidates)
  "Return CANDIDATES by descending score; equal scores keep their order."
  (sort (copy-sequence candidates)
        (lambda (a b) (> (ffime-candidate-score a) (ffime-candidate-score b)))))

(defun ffime-candidates-dedupe (candidates)
  "Keep the first candidate of each phrase."
  (cl-remove-duplicates candidates :key #'ffime-candidate-phrase
                        :test #'equal :from-end t))

;;; Paging

(defun ffime-candidate-list-page-count (list)
  (max 1 (ceiling (length (ffime-candidate-list-items list))
                  (ffime-candidate-list-page-size list))))

(defun ffime-candidate-list-page-items (list)
  "Return the candidates on the current page of LIST."
  (seq-take (nthcdr (* (ffime-candidate-list-page list)
                       (ffime-candidate-list-page-size list))
                    (ffime-candidate-list-items list))
            (ffime-candidate-list-page-size list)))

(defun ffime-candidate-list-next-page (list)
  (when (< (1+ (ffime-candidate-list-page list))
           (ffime-candidate-list-page-count list))
    (cl-incf (ffime-candidate-list-page list))))

(defun ffime-candidate-list-previous-page (list)
  (when (> (ffime-candidate-list-page list) 0)
    (cl-decf (ffime-candidate-list-page list))))

(defun ffime-candidate-list-nth-on-page (list n)
  "Return the Nth (1-based) candidate on the current page of LIST, or nil."
  (nth (1- n) (ffime-candidate-list-page-items list)))

(defun ffime-candidate--label (candidate)
  "Return the annotation of CANDIDATE, or else the code of its dictionary entry."
  (or (ffime-candidate-annotation candidate)
      (let ((source (ffime-candidate-source candidate)))
        (and (ffime-entry-p source) (ffime-entry-code source)))))

(defun ffime-candidate-list-format (list &optional with-labels)
  "Return LIST's current page as \"1.phrase 2.phrase (page/pages)\".
With WITH-LABELS each phrase is followed by its annotation or code.
When there are several pages, the indicator names the paging keys."
  (let ((pages (ffime-candidate-list-page-count list)))
    (concat
     (string-join
      (cl-loop for candidate in (ffime-candidate-list-page-items list)
               for number from 1
               collect (let ((label (and with-labels (ffime-candidate--label candidate))))
                         (format "%d.%s%s" number (ffime-candidate-phrase candidate)
                                 (if label (concat " " label) ""))))
      " ")
     (when (> pages 1)
       (format " (%d/%d; Tab/S-Tab)" (1+ (ffime-candidate-list-page list)) pages)))))

(provide 'ffime-candidates)
;;; ffime-candidates.el ends here
