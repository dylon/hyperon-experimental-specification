; §14.4 — negative test for change state bad type: should raise an Error atom.
!(case (change-state! 1 2)
  (((Error $a $c) caught)
   ($_ other)))
