; §06.6 — chain with too few arguments raises a bad-shape error.
!(case (chain 1 2)
  (((Error $a $c) caught)
   ($_ other)))
