; §14.4 — negative test for get state bad type: should raise an Error atom.
!(case (get-state 1)
  (((Error $a $c) caught)
   ($_ other)))
