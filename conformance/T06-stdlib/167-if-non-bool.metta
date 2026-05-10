; §11.4 — negative test for if non bool: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (if 1 yes no)
  (((Error $a $c) caught)
   ($_ other)))
