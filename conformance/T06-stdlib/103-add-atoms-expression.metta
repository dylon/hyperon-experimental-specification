; Test: add-atoms adds each child of an unevaluated expression without reducing
; Spec: §14.5, §B.5
!(bind! &s (new-space))
!(add-atoms &s ((: a Foo) (: b Bar)))
!(match &s (: $x $t) ($x $t))
