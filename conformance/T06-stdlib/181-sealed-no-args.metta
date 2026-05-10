; §11.6 — negative test for sealed no args: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (sealed)
  (((Error $a $c) caught)
   ($_ other)))
