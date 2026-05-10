; §15.2 — negative test for trace bad shape: should raise an Error atom.
!(case (trace! 1)
  (((Error $a $c) caught)
   ($_ other)))
