; §12.4 — negative test for foldl atom bad fn: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (foldl-atom (1 2 3) bad-init bad-fn $x $y)
  (((Error $a $c) caught)
   ($_ other)))
