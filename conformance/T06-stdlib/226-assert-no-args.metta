; §15.3 — negative test for assert no args: should raise an Error atom.
!(case (assert)
  (((Error $a $c) caught)
   ($_ other)))
