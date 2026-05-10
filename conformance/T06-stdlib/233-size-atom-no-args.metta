; §12.2 — negative test for size atom no args: should raise an Error atom.
!(case (size-atom)
  (((Error $a $c) caught)
   ($_ other)))
