; §12.4 — negative test for filter atom bad pred: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (filter-atom (1 2 3) $x bad-pred)
  (((Error $a $c) caught)
   ($_ other)))
