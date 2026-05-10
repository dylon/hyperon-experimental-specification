; §11.6 — negative test for equal eq one arg: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (== 1)
  (((Error $a $c) caught)
   ($_ other)))
