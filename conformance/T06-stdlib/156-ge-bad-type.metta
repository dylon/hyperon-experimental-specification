; §13.3 — negative test for ge bad type: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (>= 1 "x")
  (((Error $a $c) caught)
   ($_ other)))
