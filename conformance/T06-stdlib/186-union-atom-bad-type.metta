; §12.4 — negative test for union atom bad type: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (union-atom (1 2) bad)
  (((Error $a $c) caught)
   ($_ other)))
