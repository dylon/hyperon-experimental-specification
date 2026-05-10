; §13.4 — negative test for not bad type: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (not 1)
  (((Error $a $c) caught)
   ($_ other)))
