;;; ffime-trie.el --- Prefix tree over sequences of units  -*- lexical-binding: t; -*-

;; A key is a list of units (pinyin syllables, kana characters, sign names ...).
;; Each node holds the values stored under exactly that key and a hash table
;; of children.  Used for prefix lookup and for "which prefixes of this input
;; are words" (the core step of a segmenting converter).

(require 'cl-lib)

(cl-defstruct (ffime-trie (:constructor ffime-trie-create) (:copier nil))
  (children nil)   ; hash table unit -> node, or nil for a leaf
  (values nil))    ; values stored at exactly this key, newest first

(defun ffime-trie-insert (trie units value)
  "Store VALUE under the key UNITS (a list) in TRIE."
  (let ((node trie))
    (dolist (unit units)
      (let ((children (or (ffime-trie-children node)
                          (setf (ffime-trie-children node)
                                (make-hash-table :test #'equal)))))
        (setq node (or (gethash unit children)
                       (puthash unit (ffime-trie-create) children)))))
    (push value (ffime-trie-values node))
    value))

(defun ffime-trie--find (trie units)
  "Return the node reached by UNITS, or nil."
  (let ((node trie))
    (while (and node units)
      (setq node (and (ffime-trie-children node)
                      (gethash (pop units) (ffime-trie-children node)))))
    node))

(defun ffime-trie-lookup (trie units)
  "Return the values stored under exactly UNITS, in insertion order."
  (when-let* ((node (ffime-trie--find trie units)))
    (reverse (ffime-trie-values node))))

(defun ffime-trie--walk (node function)
  "Call FUNCTION on every value at or below NODE."
  (dolist (value (reverse (ffime-trie-values node)))
    (funcall function value))
  (when (ffime-trie-children node)
    (maphash (lambda (_unit child) (ffime-trie--walk child function))
             (ffime-trie-children node))))

(defun ffime-trie-prefix (trie units &optional limit)
  "Return values of every key that starts with UNITS, in no useful order.
Stop after LIMIT values when LIMIT is non-nil."
  (let ((node (ffime-trie--find trie units)) (found nil) (count 0))
    (when node
      (catch 'full
        (ffime-trie--walk node (lambda (value)
                                 (push value found)
                                 (cl-incf count)
                                 (when (and limit (>= count limit))
                                   (throw 'full nil))))))
    (nreverse found)))

(defun ffime-trie-common-prefixes (trie units)
  "Return (N . VALUES) for each N such that the first N of UNITS is a key.
Shortest prefix first.  This is the lattice-building step of a segmenter."
  (let ((node trie) (n 0) (result nil))
    (while (and node units)
      (setq node (and (ffime-trie-children node)
                      (gethash (pop units) (ffime-trie-children node))))
      (cl-incf n)
      (when (and node (ffime-trie-values node))
        (push (cons n (reverse (ffime-trie-values node))) result)))
    (nreverse result)))

(provide 'ffime-trie)
;;; ffime-trie.el ends here
