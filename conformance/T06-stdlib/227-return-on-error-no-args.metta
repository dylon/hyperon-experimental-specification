; §11.7 — negative test for return on error no args: should raise an Error atom.
!(case (return-on-error)
  (((Error $a $c) caught)
   ($_ other)))
