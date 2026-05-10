; §13.5 — negative test for acos math bad type: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (acos-math "x")
  (((Error $a $c) caught)
   ($_ other)))
