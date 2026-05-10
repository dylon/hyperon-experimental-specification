; §14.2 — negative test for add reducts bad type: should raise an Error atom.
!(case (add-reducts 1 2)
  (((Error $a $c) caught)
   ($_ other)))
