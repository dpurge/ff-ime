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

(defun ffime-segment--better-p (words frequency best)
  "Non-nil when WORDS and FREQUENCY beat the (WORDS FREQUENCY . PATH) BEST."
  (or (null best)
      (< words (car best))
      (and (= words (car best)) (> frequency (cadr best)))))

(defun ffime-segment (dictionary units)
  "Return the best chain of entries of DICTIONARY that spells all of UNITS, or nil.
The chain has at least two entries; a reading that is one word is a plain
dictionary lookup, not a segmentation."
  (let* ((n (length units))
         (best (make-vector (1+ n) nil)))
    (aset best 0 (list 0 0))                  ; (WORDS FREQUENCY . PATH, newest first)
    (dotimes (start n)
      (when-let* ((here (aref best start)))
        (pcase-dolist (`(,length . ,entries)
                       (ffime-dictionary-common-prefixes dictionary (nthcdr start units)))
          (let* ((entry (car entries))
                 (end (+ start length))
                 (words (1+ (car here)))
                 (frequency (+ (cadr here) (or (ffime-entry-frequency entry) 0))))
            (when (ffime-segment--better-p words frequency (aref best end))
              (aset best end (cons words (cons frequency
                                               (cons entry (cddr here))))))))))
    (when-let* ((result (aref best n)))
      (when (> (car result) 1)
        (reverse (cddr result))))))

(provide 'ffime-engine-segment)
;;; ffime-engine-segment.el ends here
