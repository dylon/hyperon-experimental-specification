; §11.5 — negative test for quote no args: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (quote)
  (((Error $a $c) caught)
   ($_ other)))
