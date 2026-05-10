; Test: (pragma! interpreter bare-minimal) dispatches to kernel eval directly
; Spec: §9.8.1, §10
!(pragma! interpreter bare-minimal)
!(eval (+ 1 2))
