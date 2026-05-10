; §11 — if-decons-expr on non-empty expression takes the then-branch
; binding $h to head and $t to tail.
!(if-decons-expr (1 2 3) $h $t (cons-atom $h $t) empty)
