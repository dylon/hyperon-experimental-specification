; §12.2 — negative test for decons atom bad shape: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (decons-atom 5)
  (((Error $a $c) caught)
   ($_ other)))
