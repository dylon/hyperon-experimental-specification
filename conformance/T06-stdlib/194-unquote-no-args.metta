; §11.5 — negative test for unquote no args: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (unquote)
  (((Error $a $c) caught)
   ($_ other)))
