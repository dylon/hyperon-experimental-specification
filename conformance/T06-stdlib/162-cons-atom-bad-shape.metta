; §12.2 — negative test for cons atom bad shape: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (cons-atom 1 2)
  (((Error $a $c) caught)
   ($_ other)))
