; §12.4 — negative test for unique atom bad type: should raise an Error atom.
; Uses `case` to match the error code symbolically.
!(case (unique-atom 5)
  (((Error $a $c) caught)
   ($_ other)))
