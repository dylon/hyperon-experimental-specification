; Test: unknown escape sequence \q in a string
; Spec: §01.4.2 — implementations MAY reject as error OR preserve literally
; as "\q" (two-character sequence)
"hello\qworld"
