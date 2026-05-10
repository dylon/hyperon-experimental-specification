; §12.4 — negative test for max atom empty: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (max-atom ())
  (((Error $a $c) caught)
   ($_ other)))
