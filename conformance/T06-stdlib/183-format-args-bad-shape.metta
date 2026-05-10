; §16.2 — negative test for format args bad shape: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (format-args 1 2)
  (((Error $a $c) caught)
   ($_ other)))
