; §11.6 — negative test for equal eq no args: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (==)
  (((Error $a $c) caught)
   ($_ other)))
