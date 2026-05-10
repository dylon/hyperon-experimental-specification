; §14.2 — negative test for add reduct bad type: should raise an Error atom.
!(case (add-reduct 1 2)
  (((Error $a $c) caught)
   ($_ other)))
