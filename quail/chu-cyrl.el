;;; -*- lexical-binding: t; -*-

(require 'quail)

(quail-define-package
  "chu-cyrl" "UTF-8" "chu<" t
  "Church Slavonic input method."
  nil t nil nil nil nil nil nil nil nil t)

;; https://ponomar.net/cukeyb2.html

(quail-define-rules
("A" "А")
("a" "а")
("B" "Б")
("b" "б")
("V" "В")
("v" "в")
("G" "Г")
("g" "г")
("D" "Д")
("d" "д")
("E" "Е")
("e" "е")
;; no key yet: ("" "є")
("Zh" "Ж")
("zh" "ж")
;; no key yet: ("" "Ѕ")
;; no key yet: ("" "ѕ")
("Z" "З")
("z" "з")
;; no key yet: ("" "ꙁ")
("I" "И")
("i" "и")
;; no key yet: ("" "Й")
;; no key yet: ("" "й")
;; no key yet: ("" "І")
;; no key yet: ("" "і")
;; no key yet: ("" "Ї")
;; no key yet: ("" "ї")
("K" "К")
("k" "к")
("L" "Л")
("l" "л")
("M" "М")
("m" "м")
("N" "Н")
("n" "н")
("O" "О")
("o" "о")
;; no key yet: ("" "Ѻ")
;; no key yet: ("" "ѻ")
;; no key yet: ("" "Ѡ")
;; no key yet: ("" "ѡ")
;; no key yet: ("" "Ѿ")
;; no key yet: ("" "ѿ")
("P" "П")
("p" "п")
("R" "Р")
("r" "р")
("S" "С")
("s" "с")
("T" "Т")
("t" "т")
("U" "У")
("u" "ᲂ")
;; no key yet: ("" "у")
;; no key yet: ("" "Ꙋ")
;; no key yet: ("" "ꙋ")
("F" "Ф")
("f" "ф")
("H" "Х")
("h" "х")
("C" "Ц")
("c" "ц")
;; no key yet: ("" "Ч")
;; no key yet: ("" "ч")
;; no key yet: ("" "Ш")
;; no key yet: ("" "ш")
;; no key yet: ("" "Щ")
;; no key yet: ("" "щ")
;; no key yet: ("" "Ъ")
;; no key yet: ("" "ъ")
("Y" "Ы")
("y" "ы")
;; no key yet: ("" "Ь")
;; no key yet: ("" "ь")
;; no key yet: ("" "Ѣ")
;; no key yet: ("" "ѣ")
;; no key yet: ("" "Ю")
;; no key yet: ("" "ю")
;; no key yet: ("" "Ꙗ")
;; no key yet: ("" "ꙗ")
;; no key yet: ("" "Ѧ")
;; no key yet: ("" "ѧ")
;; no key yet: ("" "Ѽ")
;; no key yet: ("" "ѽ")
;; no key yet: ("" "Ѫ")
;; no key yet: ("" "ѫ")
;; no key yet: ("" "Ѯ")
;; no key yet: ("" "ѯ")
;; no key yet: ("" "Ѱ")
;; no key yet: ("" "ѱ")
;; no key yet: ("" "Ѳ")
;; no key yet: ("" "ѳ")
;; no key yet: ("" "Ѵ")
;; no key yet: ("" "ѵ")
;; no key yet: ("" "Ѷ")
;; no key yet: ("" "ѷ")

;; diacritical marks

;; no key yet: ("" "́")  ;; оксия
;; no key yet: ("" "̀")  ;; вария
;; no key yet: ("" "̑") ;; камора
;; no key yet: ("" "҆") ;; звательце
;; no key yet: ("" "҆́") ;; исо
;; no key yet: ("" "҆̀") ;; апостроф
;; no key yet: ("" "҃") ;; титло
;; no key yet: ("" "̾") ;; ерок

;; letter titla

;; no key yet: ("" "ⷠ҇") ;; буки-титло
;; no key yet: ("" "ⷡ҇") ;; веди-титло
;; no key yet: ("" "ⷢ҇") ;; глагол-титло
;; no key yet: ("" "ⷣ")  ;; добро-титло
;; no key yet: ("" "ⷩ҇") ;; наш-титло
;; no key yet: ("" "ⷪ҇") ;; он-титло
;; no key yet: ("" "ⷬ҇") ;; рцы-титло
;; no key yet: ("" "ⷭ҇") ;; слово-титло
)

(provide 'chu-cyrl)
