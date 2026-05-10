; §14.4 — negative test for new state no args: should raise an Error atom.
!(case (new-state)
  (((Error $a $c) caught)
   ($_ other)))
