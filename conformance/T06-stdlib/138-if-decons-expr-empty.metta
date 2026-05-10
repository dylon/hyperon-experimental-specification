; §11 — if-decons-expr on empty expression takes the else-branch
!(if-decons-expr () $h $t (cons-atom $h $t) empty)
