; §13.5 — negative test for trunc math bad type: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (trunc-math "x")
  (((Error $a $c) caught)
   ($_ other)))
