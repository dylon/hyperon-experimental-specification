; §14.2 — negative test for match bad type: should raise an Error atom.
!(case (match 1 2 3)
  (((Error $a $c) caught)
   ($_ other)))
