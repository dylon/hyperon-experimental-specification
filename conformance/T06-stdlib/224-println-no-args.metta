; §15.2 — negative test for println no args: should raise an Error atom.
!(case (println!)
  (((Error $a $c) caught)
   ($_ other)))
