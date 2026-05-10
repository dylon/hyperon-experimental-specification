; §11.4 — negative test for if equal bad shape: should raise an Error atom.
!(case (if-equal 1)
  (((Error $a $c) caught)
   ($_ other)))
