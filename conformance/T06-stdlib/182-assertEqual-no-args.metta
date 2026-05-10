; §15.3 — negative test for assertEqual no args: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (assertEqual)
  (((Error $a $c) caught)
   ($_ other)))
