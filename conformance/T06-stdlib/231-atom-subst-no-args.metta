; §12.5 — negative test for atom subst no args: should raise an Error atom.
!(case (atom-subst)
  (((Error $a $c) caught)
   ($_ other)))
