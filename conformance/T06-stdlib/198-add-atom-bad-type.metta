; §14.2 — negative test for add atom bad type: should raise an Error atom.
!(case (add-atom 1 2)
  (((Error $a $c) caught)
   ($_ other)))
