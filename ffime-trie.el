;;; ffime-trie.el --- Prefix tree over sequences of units  -*- lexical-binding: t; -*-

;; A key is a list of units (pinyin syllables, kana characters, sign names ...).
;; Each node holds the values stored under exactly that key and a hash table
;; of children.  Used for prefix lookup and for "which prefixes of this input
;; are words" (the core step of a segmenting converter).

(require 'cl-lib)

(cl-defstruct (ffime-trie (:constructor ffime-trie-create) (:copier nil))
  (children nil)   ; alist unit -> node, or a hash table when large; nil for a leaf
  (values nil))    ; values stored at exactly this key, newest first

(defconst ffime-trie--alist-limit 8
  "A node with more children than this keeps them in a hash table.
Most nodes of a big dictionary have one or two children, and a hash table per
node costs far more time and memory than a short alist.")

(defun ffime-trie--child (node unit)
  "Return the child of NODE under UNIT, or nil."
  (let ((children (ffime-trie-children node)))
    (if (hash-table-p children)
        (gethash unit children)
      (cdr (assoc unit children)))))

(defun ffime-trie--add-child (node unit)
  "Make, store and return a new child of NODE under UNIT."
  (let ((child (ffime-trie-create))
        (children (ffime-trie-children node)))
    (cond
     ((hash-table-p children) (puthash unit child children))
     ((< (length children) ffime-trie--alist-limit)
      (setf (ffime-trie-children node) (cons (cons unit child) children)))
     (t
      (let ((table (make-hash-table :test #'equal)))
        (dolist (pair children) (puthash (car pair) (cdr pair) table))
        (puthash unit child table)
        (setf (ffime-trie-children node) table))))
    child))

(defun ffime-trie--map-children (function node)
  "Call FUNCTION on every child node of NODE."
  (let ((children (ffime-trie-children node)))
    (if (hash-table-p children)
        (maphash (lambda (_unit child) (funcall function child)) children)
      (dolist (pair children) (funcall function (cdr pair))))))

(defun ffime-trie-insert (trie units value)
  "Store VALUE under the key UNITS (a list) in TRIE."
  (let ((node trie))
    (dolist (unit units)
      (setq node (or (ffime-trie--child node unit)
                     (ffime-trie--add-child node unit))))
    (push value (ffime-trie-values node))
    value))

(defun ffime-trie--find (trie units)
  "Return the node reached by UNITS, or nil."
  (let ((node trie))
    (while (and node units)
      (setq node (ffime-trie--child node (pop units))))
    node))

(defun ffime-trie-lookup (trie units)
  "Return the values stored under exactly UNITS, in insertion order."
  (when-let* ((node (ffime-trie--find trie units)))
    (reverse (ffime-trie-values node))))

(defun ffime-trie--walk (node function)
  "Call FUNCTION on every value at or below NODE."
  (dolist (value (reverse (ffime-trie-values node)))
    (funcall function value))
  (ffime-trie--map-children (lambda (child) (ffime-trie--walk child function)) node))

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
      (setq node (ffime-trie--child node (pop units)))
      (cl-incf n)
      (when (and node (ffime-trie-values node))
        (push (cons n (reverse (ffime-trie-values node))) result)))
    (nreverse result)))

(provide 'ffime-trie)
;;; ffime-trie.el ends here
