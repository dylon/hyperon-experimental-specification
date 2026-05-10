; Test: get-type on an ill-typed expression returns ()
; Spec: §08.13, §12.10
!(get-type (+ 5 "4"))
