; §13.2 — negative test for arith minus bad type: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (- 5 "x")
  (((Error $a $c) caught)
   ($_ other)))
