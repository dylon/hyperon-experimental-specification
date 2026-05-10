; §13.4 — negative test for xor bad type: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (xor 1 True)
  (((Error $a $c) caught)
   ($_ other)))
