; Test: (pragma! type-check auto) makes ill-typed expressions produce Error atoms
; Spec: §08.14.1
!(pragma! type-check auto)
(: foo (-> Number Number))
!(foo "not-a-number")
