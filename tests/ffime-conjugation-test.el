;;; ffime-conjugation-test.el --- Verb forms as dictionary entries  -*- lexical-binding: t; -*-

(require 'ert)
(require 'phraseforge-ime)

(defconst ffime-conjugation-test--fixture
  (expand-file-name "fixtures/jpn-fixture.tsv"
                    (file-name-directory (or load-file-name buffer-file-name))))

(defun ffime-conjugation-test--first-four (entries)
  (seq-take entries 4))

(defun ffime-conjugation-test--forms (code phrase class)
  "Return ((CODE . PHRASE) ...) for the four forms of a verb of CLASS."
  (mapcar (lambda (e) (cons (ffime-entry-code e) (ffime-entry-phrase e)))
          (ffime-conjugation-test--first-four (ffime-conjugation-forms
           (make-ffime-entry :code code :phrase phrase :frequency 10
                             :metadata (list :pos class))))))

(defun ffime-conjugation-test--all (code phrase class)
  "Return the phrases of all forms of a verb of CLASS, in form order."
  (mapcar #'ffime-entry-phrase
          (ffime-conjugation-forms
           (make-ffime-entry :code code :phrase phrase :frequency 10
                             :metadata (list :pos class)))))

(ert-deftest ffime-conjugation-ichidan ()
  (should (equal (ffime-conjugation-test--forms "たべる" "食べる" "verb-ichidan")
                 '(("たべます" . "食べます") ("たべない" . "食べない")
                   ("たべた" . "食べた") ("たべて" . "食べて")))))

(ert-deftest ffime-conjugation-godan-classes ()
  (should (equal (ffime-conjugation-test--forms "のむ" "飲む" "verb-godan-mu")
                 '(("のみます" . "飲みます") ("のまない" . "飲まない")
                   ("のんだ" . "飲んだ") ("のんで" . "飲んで"))))
  (should (equal (ffime-conjugation-test--forms "かく" "書く" "verb-godan-ku")
                 '(("かきます" . "書きます") ("かかない" . "書かない")
                   ("かいた" . "書いた") ("かいて" . "書いて"))))
  (should (equal (ffime-conjugation-test--forms "いく" "行く" "verb-godan-iku")
                 '(("いきます" . "行きます") ("いかない" . "行かない")
                   ("いった" . "行った") ("いって" . "行って"))))
  (should (equal (ffime-conjugation-test--forms "かう" "買う" "verb-godan-u")
                 '(("かいます" . "買います") ("かわない" . "買わない")
                   ("かった" . "買った") ("かって" . "買って"))))
  (should (equal (ffime-conjugation-test--forms "はなす" "話す" "verb-godan-su")
                 '(("はなします" . "話します") ("はなさない" . "話さない")
                   ("はなした" . "話した") ("はなして" . "話して"))))
  (should (equal (ffime-conjugation-test--forms "およぐ" "泳ぐ" "verb-godan-gu")
                 '(("およぎます" . "泳ぎます") ("およがない" . "泳がない")
                   ("およいだ" . "泳いだ") ("およいで" . "泳いで")))))

(ert-deftest ffime-conjugation-irregular ()
  (should (equal (ffime-conjugation-test--forms "くる" "来る" "verb-kuru")
                 '(("きます" . "来ます") ("こない" . "来ない")
                   ("きた" . "来た") ("きて" . "来て"))))
  (should (equal (ffime-conjugation-test--forms "べんきょうする" "勉強する" "verb-suru")
                 '(("べんきょうします" . "勉強します") ("べんきょうしない" . "勉強しない")
                   ("べんきょうした" . "勉強した") ("べんきょうして" . "勉強して")))))

(ert-deftest ffime-conjugation-i-adjective ()
  (should (equal (ffime-conjugation-test--forms "おおきい" "大きい" "adj-i")
                 '(("おおきくない" . "大きくない") ("おおきかった" . "大きかった")
                   ("おおきくて" . "大きくて") ("おおきく" . "大きく")))))

(ert-deftest ffime-conjugation-adjective-sentence ()
  (let ((d (ffime-dictionary-load-tsv ffime-conjugation-test--fixture
                                      :language 'jpn :separator ""
                                      :expand #'ffime-conjugation-expand)))
    (should (equal (mapcar #'ffime-entry-phrase
                           (ffime-segment d (mapcar #'string "ほんはたかくなかった")))
                   '("本" "は" "高くなかった")))
    (should (equal (mapcar #'ffime-entry-phrase
                           (ffime-segment d (mapcar #'string "ほんはおおきかった")))
                   '("本" "は" "大きかった")))))

(ert-deftest ffime-conjugation-other-verb-forms ()
  ;; potential passive causative volitional conditional tara imperative
  (should (equal (seq-take (nthcdr 4 (ffime-conjugation-test--all "たべる" "食べる" "verb-ichidan")) 7)
                 '("食べられる" "食べられる" "食べさせる" "食べよう" "食べれば" "食べたら" "食べろ")))
  (should (equal (seq-take (nthcdr 4 (ffime-conjugation-test--all "のむ" "飲む" "verb-godan-mu")) 7)
                 '("飲める" "飲まれる" "飲ませる" "飲もう" "飲めば" "飲んだら" "飲め")))
  (should (equal (seq-take (nthcdr 4 (ffime-conjugation-test--all "かう" "買う" "verb-godan-u")) 7)
                 '("買える" "買われる" "買わせる" "買おう" "買えば" "買ったら" "買え")))
  (should (equal (seq-take (nthcdr 4 (ffime-conjugation-test--all "いく" "行く" "verb-godan-iku")) 7)
                 '("行ける" "行かれる" "行かせる" "行こう" "行けば" "行ったら" "行け")))
  (should (equal (seq-take (nthcdr 4 (ffime-conjugation-test--all "およぐ" "泳ぐ" "verb-godan-gu")) 7)
                 '("泳げる" "泳がれる" "泳がせる" "泳ごう" "泳げば" "泳いだら" "泳げ")))
  (should (equal (seq-take (nthcdr 4 (ffime-conjugation-test--all "はなす" "話す" "verb-godan-su")) 7)
                 '("話せる" "話される" "話させる" "話そう" "話せば" "話したら" "話せ")))
  (should (equal (seq-take (nthcdr 4 (ffime-conjugation-test--all "くる" "来る" "verb-kuru")) 7)
                 '("来られる" "来られる" "来させる" "来よう" "来れば" "来たら" "来い")))
  (should (equal (seq-take (nthcdr 4 (ffime-conjugation-test--all "する" "する" "verb-suru")) 7)
                 '("できる" "される" "させる" "しよう" "すれば" "したら" "しろ"))))

(ert-deftest ffime-conjugation-godan-tsu-nu-bu-ru ()
  (should (equal (seq-take (ffime-conjugation-test--all "まつ" "待つ" "verb-godan-tsu") 11)
                 '("待ちます" "待たない" "待った" "待って" "待てる" "待たれる" "待たせる"
                   "待とう" "待てば" "待ったら" "待て")))
  (should (equal (nth 3 (ffime-conjugation-test--all "しぬ" "死ぬ" "verb-godan-nu")) "死んで"))
  (should (equal (nth 6 (ffime-conjugation-test--all "あそぶ" "遊ぶ" "verb-godan-bu")) "遊ばせる"))
  (should (equal (nth 10 (ffime-conjugation-test--all "かえる" "帰る" "verb-godan-ru")) "帰れ")))

(ert-deftest ffime-conjugation-ii-good ()
  (should (equal (ffime-conjugation-test--forms "いい" "いい" "adj-ii")
                 '(("よくない" . "よくない") ("よかった" . "よかった")
                   ("よくて" . "よくて") ("よく" . "よく"))))
  ;; the kanji spelling is a row of its own, an ordinary i-adjective
  (should (equal (ffime-conjugation-test--forms "よい" "良い" "adj-i")
                 '(("よくない" . "良くない") ("よかった" . "良かった")
                   ("よくて" . "良くて") ("よく" . "良く"))))
  ;; compounds: the reading has よ, the phrase keeps its 良
  (should (equal (ffime-conjugation-test--forms "かっこいい" "格好良い" "adj-ii")
                 '(("かっこよくない" . "格好良くない") ("かっこよかった" . "格好良かった")
                   ("かっこよくて" . "格好良くて") ("かっこよく" . "格好良く"))))
  (should (equal (ffime-conjugation-test--forms "かっこいい" "格好いい" "adj-ii")
                 '(("かっこよくない" . "格好よくない") ("かっこよかった" . "格好よかった")
                   ("かっこよくて" . "格好よくて") ("かっこよく" . "格好よく"))))
  (should-error (ffime-conjugation-test--forms "いい" "良" "adj-ii")))

;;; Slice 5: more forms and transcription of generated forms

(defun ffime-conjugation-test--tail (code phrase class)
  "Return the forms after the first eleven (the slice 5 forms) of a verb."
  (nthcdr 11 (ffime-conjugation-test--all code phrase class)))

(ert-deftest ffime-conjugation-polite-negative-and-desire-forms ()
  ;; polite-past polite-negative polite-negative-past polite-volitional
  ;; negative-past negative-te causative-passive desire
  (should (equal (ffime-conjugation-test--tail "たべる" "食べる" "verb-ichidan")
                 '("食べました" "食べません" "食べませんでした" "食べましょう"
                   "食べなかった" "食べなくて" "食べさせられる" "食べたい")))
  (should (equal (ffime-conjugation-test--tail "のむ" "飲む" "verb-godan-mu")
                 '("飲みました" "飲みません" "飲みませんでした" "飲みましょう"
                   "飲まなかった" "飲まなくて" "飲ませられる" "飲みたい")))
  (should (equal (ffime-conjugation-test--tail "する" "する" "verb-suru")
                 '("しました" "しません" "しませんでした" "しましょう"
                   "しなかった" "しなくて" "させられる" "したい")))
  (should (equal (ffime-conjugation-test--tail "くる" "来る" "verb-kuru")
                 '("来ました" "来ません" "来ませんでした" "来ましょう"
                   "来なかった" "来なくて" "来させられる" "来たい"))))

(ert-deftest ffime-conjugation-i-adjective-conditional-and-negative-past ()
  (should (equal (nthcdr 4 (ffime-conjugation-test--all "おおきい" "大きい" "adj-i"))
                 '("大きければ" "大きかったら" "大きくなかった")))
  (should (equal (nthcdr 4 (ffime-conjugation-test--all "いい" "いい" "adj-ii"))
                 '("よければ" "よかったら" "よくなかった"))))

(defun ffime-conjugation-test--transcriptions (code phrase transcription class)
  (mapcar #'ffime-entry-transcription
          (ffime-conjugation-forms
           (make-ffime-entry :code code :phrase phrase :frequency 10
                             :transcription transcription :metadata (list :pos class)))))

(ert-deftest ffime-conjugation-generated-forms-get-a-transcription ()
  (let ((forms (ffime-conjugation-test--transcriptions "たべる" "食べる" "taberu" "verb-ichidan")))
    (should (equal (nth 0 forms) "tabemasu"))
    (should (equal (nth 7 forms) "tabeyō"))              ; volitional, long ō
    (should (equal (nth 14 forms) "tabemashō")))         ; polite volitional, しょ
  (let ((forms (ffime-conjugation-test--transcriptions "かう" "買う" "kau" "verb-godan-u")))
    (should (equal (nth 2 forms) "katta"))               ; doubled t
    (should (equal (nth 3 forms) "katte")))
  (let ((forms (ffime-conjugation-test--transcriptions "まつ" "待つ" "matsu" "verb-godan-tsu")))
    (should (equal (nth 0 forms) "machimasu")))
  (let ((forms (ffime-conjugation-test--transcriptions
                "べんきょうする" "勉強する" "benkyō suru" "verb-suru")))
    (should (equal (nth 0 forms) "benkyō shimasu")))
  (let ((forms (ffime-conjugation-test--transcriptions "おおきい" "大きい" "ōkii" "adj-i")))
    (should (equal (nth 0 forms) "ōkikunai")))
  ;; no transcription on the row: none on the forms
  (should-not (delq nil (ffime-conjugation-test--transcriptions
                         "たべる" "食べる" nil "verb-ichidan"))))

(ert-deftest ffime-conjugation-sentences-with-the-new-forms ()
  (let ((d (ffime-dictionary-load-tsv ffime-conjugation-test--fixture
                                      :language 'jpn :separator ""
                                      :expand #'ffime-conjugation-expand)))
    (cl-flet ((chain (reading)
                (mapcar #'ffime-entry-phrase
                        (ffime-segment d (mapcar #'string reading)))))
      (should (equal (chain "みずをのみませんでした") '("水" "を" "飲みませんでした")))
      (should (equal (chain "ほんをたべなかった") '("本" "を" "食べなかった")))
      (should (equal (chain "たべています") '("食べて" "います")))
      (should (equal (chain "たべさせられました") nil))   ; one word, no chain
      (should (equal (chain "ほんをたべたくなかった") '("本" "を" "食べたくなかった")))
      (should (equal (chain "みずをのめませんでした") '("水" "を" "飲めませんでした")))
      ;; a na-adjective is a plain word followed by the copula words
      (should (equal (chain "ほんはしずかでした") '("本" "は" "静か" "でした")))
      (should (equal (chain "しずかなほん") '("静か" "な" "本"))))))

(ert-deftest ffime-conjugation-derived-forms-conjugate-again ()
  (let ((d (ffime-dictionary-load-tsv ffime-conjugation-test--fixture
                                      :language 'jpn :separator ""
                                      :expand #'ffime-conjugation-expand)))
    (cl-flet ((phrases (code) (mapcar #'ffime-entry-phrase
                                      (ffime-dictionary-exact d (mapcar #'string code)))))
      (should (member "食べさせられました" (phrases "たべさせられました")))
      (should (member "食べたかった" (phrases "たべたかった")))
      (should (member "飲めない" (phrases "のめない")))
      (should (member "食べたくなかった" (phrases "たべたくなかった")))
      (should (equal (ffime-entry-transcription
                      (car (ffime-dictionary-exact d (mapcar #'string "たべたくない"))))
                     "tabetakunai")))))

(ert-deftest ffime-conjugation-wrong-class-is-an-error ()
  (should-error (ffime-conjugation-test--forms "のむ" "飲む" "verb-godan-ku")))

(ert-deftest ffime-conjugation-not-a-verb ()
  (should-not (ffime-conjugation-forms
               (make-ffime-entry :code "ひと" :phrase "人")))
  (should-not (ffime-conjugation-forms
               (make-ffime-entry :code "ひと" :phrase "人" :metadata '(:pos "noun")))))

(ert-deftest ffime-conjugation-expand-adds-entries-and-sentences-segment ()
  (let ((d (ffime-dictionary-load-tsv ffime-conjugation-test--fixture
                                      :language 'jpn :separator ""
                                      :expand #'ffime-conjugation-expand)))
    (should (equal (mapcar #'ffime-entry-phrase (ffime-dictionary-exact d '("た" "べ" "ま" "す")))
                   '("食べます")))
    (should (equal (mapcar #'ffime-entry-phrase
                           (ffime-segment d (mapcar #'string "みずをのみます")))
                   '("水" "を" "飲みます")))))

(ert-deftest ffime-jpn-jpan-method-types-conjugated-forms ()
  (should (equal (car (ffime-pinyin-test--run-method "jpn-jpan" ?t "abemasu "))
                 (list ?食 ?べ ?ま ?す)))
  (should (equal (car (ffime-pinyin-test--run-method "jpn-jpan" ?w "atashihamizuwonomimasu "))
                 (mapcar #'identity "私は水を飲みます"))))

(provide 'ffime-conjugation-test)
;;; ffime-conjugation-test.el ends here
