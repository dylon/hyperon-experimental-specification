; §12.5 — negative test for atom subst bad shape: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (atom-subst foo bar)
  (((Error $a $c) caught)
   ($_ other)))
