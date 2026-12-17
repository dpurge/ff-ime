;;; jmdict-to-tsv.el --- Convert JMdict_e (XML) to dictionaries/jpn-jpan-jmdict.tsv  -*- lexical-binding: t; -*-

;; Usage (see `task dictionary-jmdict'):
;;   emacs -Q --batch -L . -L engines -l scripts/jmdict-to-tsv.el \
;;         -f ffime-jmdict-main JMdict_e dictionaries/jpn-jpan-jmdict.tsv
;; The input is the unpacked JMdict_e XML file (not the .gz).
;;
;; Only common words are kept: entries with a priority tag (ke_pri / re_pri:
;; news1/2, ichi1/2, spec1/2, gai1/2, nfNN).  One row is written for every
;; spelling of a word with its reading.  The part of speech of the first sense
;; becomes the `pos' metadata that `ffime-engine-conjugation' understands; a row
;; whose forms the conjugation code rejects keeps no `pos' (it stays a plain word).
;; Nouns that take する also get a row for the suru verb (勉強 -> 勉強する).
;;
;; JMdict is the property of the Electronic Dictionary Research and Development
;; Group, licensed under CC BY-SA 4.0 (https://www.edrdg.org/edrdg/licence.html);
;; the file written here is a derivative and carries that notice.

(require 'cl-lib)
(require 'subr-x)
(require 'ffime-dictionary)
(require 'ffime-engine-conjugation)

(defconst ffime-jmdict--pos-classes
  '(("v1" . "verb-ichidan") ("v5u" . "verb-godan-u") ("v5k" . "verb-godan-ku")
    ("v5k-s" . "verb-godan-iku") ("v5g" . "verb-godan-gu") ("v5s" . "verb-godan-su")
    ("v5t" . "verb-godan-tsu") ("v5n" . "verb-godan-nu") ("v5b" . "verb-godan-bu")
    ("v5m" . "verb-godan-mu") ("v5r" . "verb-godan-ru")
    ("vs-i" . "verb-suru") ("vs-s" . "verb-suru") ("vk" . "verb-kuru")
    ("adj-i" . "adj-i") ("adj-ix" . "adj-ix") ("adj-na" . "adj-na"))
  "JMdict part-of-speech entity -> class of `ffime-engine-conjugation'.
adj-ix (いい and compounds) is resolved per row, see `ffime-jmdict--class'.")

(defun ffime-jmdict--unescape (text)
  (let ((text (replace-regexp-in-string "&lt;" "<" text t t)))
    (setq text (replace-regexp-in-string "&gt;" ">" text t t))
    (setq text (replace-regexp-in-string "&quot;" "\"" text t t))
    (setq text (replace-regexp-in-string "&apos;" "'" text t t))
    (replace-regexp-in-string "&amp;" "&" text t t)))

(defun ffime-jmdict--hiragana (kana)
  "Return KANA with katakana changed to hiragana, or nil when it has other characters."
  (let ((out (mapcar (lambda (char)
                       (cond ((<= #x30A1 char #x30F6) (- char #x60))
                             ((or (<= #x3041 char #x3096) (eq char ?ー)) char)))
                     kana)))
    (unless (memq nil out) (apply #'string out))))

(defun ffime-jmdict--priority (tags)
  "Return a frequency (0 when none) for the priority TAGS of a spelling or reading.
nf01 (the most frequent 500 words) scores 1000 and nf48 about 300; ichi1, news1,
spec1 and gai1 score 300, their level 2 tags 100."
  (let ((best 0))
    (dolist (tag tags best)
      (setq best
            (max best
                 (cond ((string-match "\\`nf\\([0-9]+\\)\\'" tag)
                        (max 300 (- 1000 (* 15 (1- (string-to-number (match-string 1 tag)))))))
                       ((member tag '("ichi1" "news1" "spec1" "gai1")) 300)
                       ((member tag '("ichi2" "news2" "spec2" "gai2")) 100)
                       (t 0)))))))

(defun ffime-jmdict--all (regexp text)
  "Return the first group of every match of REGEXP in TEXT."
  (let ((start 0) (found nil))
    (while (string-match regexp text start)
      (push (match-string 1 text) found)
      (setq start (match-end 0)))
    (nreverse found)))

(defun ffime-jmdict--class (pos code phrase)
  "Return the conjugation class for the JMdict POS tags of a row, or nil."
  (when-let* ((tag (cl-find-if (lambda (tag) (assoc tag ffime-jmdict--pos-classes)) pos))
              (class (cdr (assoc tag ffime-jmdict--pos-classes))))
    (if (equal class "adj-ix")
        (if (string-suffix-p "いい" code) "adj-ii" "adj-i")
      class)))

(defun ffime-jmdict--conjugates-p (code phrase class)
  "Non-nil when `ffime-engine-conjugation' accepts a row CODE PHRASE of CLASS."
  (and (not (equal class "adj-na"))
       (condition-case nil
           (progn (ffime-conjugation-forms
                   (make-ffime-entry :code code :phrase phrase :frequency 1
                                     :metadata (list :pos class)))
                  t)
         (error nil))))

(defun ffime-jmdict--row (code phrase frequency annotation class)
  "Return the TSV fields of a row; CLASS may be nil."
  (list code phrase "" (number-to-string frequency) annotation
        (if class (concat "pos=" class) "")))

(defun ffime-jmdict--entry-rows (entry)
  "Return the rows (lists of TSV fields) of the JMdict ENTRY text."
  (let* ((kanji (mapcar (lambda (block)
                          (cons (ffime-jmdict--unescape
                                 (car (ffime-jmdict--all "<keb>\\([^<]*\\)</keb>" block)))
                                (ffime-jmdict--priority
                                 (ffime-jmdict--all "<ke_pri>\\([^<]*\\)</ke_pri>" block))))
                        (ffime-jmdict--all "\\(<k_ele>\\(?:.\\|\n\\)*?</k_ele>\\)" entry)))
         (readings (mapcar (lambda (block)
                             (list (ffime-jmdict--unescape
                                    (car (ffime-jmdict--all "<reb>\\([^<]*\\)</reb>" block)))
                                   (ffime-jmdict--priority
                                    (ffime-jmdict--all "<re_pri>\\([^<]*\\)</re_pri>" block))
                                   (mapcar #'ffime-jmdict--unescape
                                           (ffime-jmdict--all "<re_restr>\\([^<]*\\)</re_restr>" block))
                                   (string-match-p "<re_nokanji" block)))
                           (ffime-jmdict--all "\\(<r_ele>\\(?:.\\|\n\\)*?</r_ele>\\)" entry)))
         (sense (car (ffime-jmdict--all "\\(<sense>\\(?:.\\|\n\\)*?</sense>\\)" entry)))
         (pos (ffime-jmdict--all "<pos>&\\([^;]*\\);</pos>" (or sense "")))
         (glosses (mapcar #'ffime-jmdict--unescape
                          (ffime-jmdict--all "<gloss[^>]*>\\([^<]*\\)</gloss>" (or sense ""))))
         (annotation (truncate-string-to-width
                      (string-join (seq-take glosses 3) "; ") 60 nil nil "…"))
         (rows nil))
    (cl-flet ((add (code phrase frequency class)
                (when (and code (> frequency 0))
                  (when (and class (not (ffime-jmdict--conjugates-p code phrase class))
                             (not (equal class "adj-na")))
                    (setq class nil))
                  (push (ffime-jmdict--row code phrase frequency annotation class) rows))))
      (dolist (reading readings)
        (pcase-let ((`(,reb ,reading-priority ,restrict ,nokanji) reading))
          (let ((code (ffime-jmdict--hiragana reb))
                ;; A word none of whose spellings is tagged common (ああ 嗚呼) is
                ;; offered as the kana only; otherwise rare spellings (旧字体) go.
                (kana-only (cl-every (lambda (k) (= 0 (cdr k))) kanji)))
            (cond
             (kana-only
              (add code reb reading-priority
                   (ffime-jmdict--class pos code reb)))
             (nokanji nil)
             (t
              (pcase-dolist (`(,spelling . ,spelling-priority) kanji)
                (when (and (or (null restrict) (member spelling restrict))
                           (> spelling-priority 0))
                  (let ((frequency (max spelling-priority reading-priority))
                        (class (ffime-jmdict--class pos code spelling)))
                    (add code spelling frequency class)
                    (when (and (member "vs" pos) (member "n" pos))
                      (add (and code (concat code "する")) (concat spelling "する")
                           frequency "verb-suru")))))))
            (when (and kana-only (member "vs" pos) (member "n" pos))
              (add (and code (concat code "する")) (concat reb "する")
                   reading-priority "verb-suru")))))
      (nreverse rows))))

(defun ffime-jmdict-convert (input output)
  "Convert the JMdict_e XML file INPUT into the TSV file OUTPUT.  Return the row count."
  (let ((rows (make-hash-table :test #'equal))
        (created nil) (entries 0))
    (with-temp-buffer
      (let ((coding-system-for-read 'utf-8))
        (insert-file-contents input))
      (goto-char (point-min))
      (when (re-search-forward "JMdict created: \\([0-9-]+\\)" nil t)
        (setq created (match-string 1)))
      (while (search-forward "<entry>" nil t)
        (let ((start (point)))
          (search-forward "</entry>")
          (cl-incf entries)
          (dolist (row (ffime-jmdict--entry-rows (buffer-substring start (point))))
            (let* ((key (cons (nth 0 row) (nth 1 row)))
                   (old (gethash key rows)))
              (when (or (null old) (> (string-to-number (nth 3 row))
                                      (string-to-number (nth 3 old))))
                (puthash key row rows)))))))
    (let ((sorted nil))
      (maphash (lambda (_key row) (push row sorted)) rows)
      (setq sorted (sort sorted
                         (lambda (a b)
                           (if (equal (nth 0 a) (nth 0 b))
                               (if (= (string-to-number (nth 3 a)) (string-to-number (nth 3 b)))
                                   (string< (nth 1 a) (nth 1 b))
                                 (> (string-to-number (nth 3 a)) (string-to-number (nth 3 b))))
                             (string< (nth 0 a) (nth 0 b))))))
      (with-temp-file output
        (set-buffer-file-coding-system 'utf-8-unix)
        (insert "# Japanese dictionary (jpn-jpan), common words of JMdict.  GENERATED by\n"
                "# scripts/jmdict-to-tsv.el (task dictionary-jmdict); do not edit, edit\n"
                "# jpn-jpan.tsv instead: its rows win over these.\n"
                "# Columns as in jpn-jpan.tsv; no transcription (JMdict has none).\n"
                "# Source: JMdict_e" (if created (format " of %s" created) "") ", "
                (format "%d entries read, %d rows kept.\n" entries (length sorted))
                "# JMdict is the property of the Electronic Dictionary Research and\n"
                "# Development Group (EDRDG), used under the Creative Commons\n"
                "# Attribution-ShareAlike Licence (V4.0): https://www.edrdg.org/edrdg/licence.html\n"
                "# This file is a derivative and is licensed the same way.\n")
        (dolist (row sorted)
          (insert (string-join row "\t") "\n")))
      (length sorted))))

(defun ffime-jmdict-main ()
  "Command line entry: the next two arguments are the input and the output file."
  (let ((input (pop command-line-args-left))
        (output (pop command-line-args-left)))
    (unless (and input output)
      (error "Usage: -f ffime-jmdict-main JMdict_e OUTPUT.tsv"))
    (message "%d rows written to %s" (ffime-jmdict-convert input output) output)))

(provide 'jmdict-to-tsv)
;;; jmdict-to-tsv.el ends here
