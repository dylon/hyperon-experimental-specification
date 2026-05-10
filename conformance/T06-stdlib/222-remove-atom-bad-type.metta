; §14.2 — negative test for remove atom bad type: should raise an Error atom.
!(case (remove-atom 1 2)
  (((Error $a $c) caught)
   ($_ other)))
