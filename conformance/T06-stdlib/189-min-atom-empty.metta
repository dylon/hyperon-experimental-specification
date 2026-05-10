; §12.4 — negative test for min atom empty: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (min-atom ())
  (((Error $a $c) caught)
   ($_ other)))
