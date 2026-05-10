; §14.2 — negative test for add atoms bad type: should raise an Error atom.
!(case (add-atoms 1 2)
  (((Error $a $c) caught)
   ($_ other)))
