;;; ffime-engine-segment.el --- Cut a reading into dictionary words  -*- lexical-binding: t; -*-

;; Segmentation finds the best chain of dictionary words that covers the whole
;; reading.  It is a shortest-path search over a lattice: the nodes are the
;; positions between units, an edge is a dictionary word starting there (the
;; trie's common-prefix lookup lists them all at once).
;;
;; "Best" means: fewest words first, then the highest sum of frequencies.  Only
;; the frequency column is used; there are no connection tables.  For each word
;; the most frequent entry of that reading is taken.
;;
;; The module knows nothing about kana or keys: it takes a dictionary and a
;; list of units (as the dictionary's own codes are split).

(require 'cl-lib)
(require 'ffime-dictionary)

(defun ffime-segment--less-p (a b)
  "Non-nil when path A beats path B, both (UNKNOWN WORDS FREQUENCY . ENTRIES).
Fewest unknown units first, then fewest words, then the highest frequency."
  (pcase-let ((`(,au ,aw ,af . ,_) a) (`(,bu ,bw ,bf . ,_) b))
    (or (< au bu)
        (and (= au bu) (or (< aw bw) (and (= aw bw) (> af bf)))))))

(defun ffime-segment--keep (paths path count)
  "Return PATHS with PATH added, best first, at most COUNT of them."
  (seq-take (sort (cons path (copy-sequence paths)) #'ffime-segment--less-p) count))

(defun ffime-segment--unknown-p (entry)
  (equal (plist-get (ffime-entry-metadata entry) :pos) "unknown"))

(defun ffime-segment--merge-unknown (entries)
  "Join neighbouring unknown units of ENTRIES into one literal entry."
  (let ((result nil))
    (dolist (entry entries (nreverse result))
      (if (and result (ffime-segment--unknown-p entry)
               (ffime-segment--unknown-p (car result)))
          (setcar result (make-ffime-entry
                          :code (concat (ffime-entry-code (car result)) (ffime-entry-code entry))
                          :phrase (concat (ffime-entry-phrase (car result))
                                          (ffime-entry-phrase entry))
                          :frequency 0 :metadata (list :pos "unknown")))
        (push entry result)))))

(defun ffime-segment-n-best (dictionary units count &optional allow-unknown)
  "Return up to COUNT chains of entries of DICTIONARY that spell UNITS, best first.
Each chain has at least two entries; a reading that is one word is a plain
dictionary lookup, not a segmentation.  With ALLOW-UNKNOWN a unit that no word
covers stays as a literal entry (metadata :pos \"unknown\"), and a chain needs at
least one real word; chains with fewer unknown units come first."
  (let* ((n (length units))
         (best (make-vector (1+ n) nil)))
    (aset best 0 (list (list 0 0 0)))
    (dotimes (start n)
      (dolist (here (aref best start))
        (pcase-let ((`(,unknown ,words ,frequency . ,entries) here))
          (pcase-dolist (`(,length . ,found)
                         (ffime-dictionary-common-prefixes dictionary (nthcdr start units)))
            (let ((entry (car found)) (end (+ start length)))
              (aset best end
                    (ffime-segment--keep
                     (aref best end)
                     (cons unknown (cons (1+ words)
                                         (cons (+ frequency (or (ffime-entry-frequency entry) 0))
                                               (cons entry entries))))
                     count))))
          (when allow-unknown
            (let ((unit (nth start units)))
              (aset best (1+ start)
                    (ffime-segment--keep
                     (aref best (1+ start))
                     (cons (1+ unknown) (cons (1+ words)
                                              (cons frequency
                                                    (cons (make-ffime-entry
                                                           :code unit :phrase unit :frequency 0
                                                           :metadata (list :pos "unknown"))
                                                          entries))))
                     count)))))))
    ;; When one word covers everything, the plain lookup has it; cuts into
    ;; several words would only add noise next to it.
    (cl-loop for path in (and (not (eql 1 (cadr (car (aref best n))))) (aref best n))
             for chain = (ffime-segment--merge-unknown (reverse (cdddr path)))
             when (and (> (length chain) 1)
                       (or (not allow-unknown)
                           (cl-notevery #'ffime-segment--unknown-p chain)))
             collect chain)))

(defun ffime-segment (dictionary units)
  "Return the best chain of entries of DICTIONARY that spells all of UNITS, or nil.
The chain has at least two entries; a reading that is one word is a plain
dictionary lookup, not a segmentation."
  (car (ffime-segment-n-best dictionary units 1)))

(provide 'ffime-engine-segment)
;;; ffime-engine-segment.el ends here
