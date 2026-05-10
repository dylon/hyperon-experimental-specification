; §11.5 — negative test for if decons expr bad shape: should raise an Error atom.
!(case (if-decons-expr 1)
  (((Error $a $c) caught)
   ($_ other)))
