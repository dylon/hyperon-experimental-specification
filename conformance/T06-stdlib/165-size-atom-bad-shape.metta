; §12.2 — negative test for size atom bad shape: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (size-atom 5)
  (((Error $a $c) caught)
   ($_ other)))
