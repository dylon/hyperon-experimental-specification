; §11.7 — negative test for if error no args: should raise an Error atom.
!(case (if-error)
  (((Error $a $c) caught)
   ($_ other)))
