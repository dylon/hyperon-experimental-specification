; §12.2 — negative test for cons atom one arg: should raise an Error atom.
!(case (cons-atom 1)
  (((Error $a $c) caught)
   ($_ other)))
