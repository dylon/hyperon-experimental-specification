; §06.9 — decons-atom on empty () raises an error.
!(case (decons-atom ())
  (((Error $a $c) caught)
   ($_ other)))
