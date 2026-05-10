; §12.4 — negative test for map atom bad fn: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (map-atom (1 2 3) bad-fn)
  (((Error $a $c) caught)
   ($_ other)))
