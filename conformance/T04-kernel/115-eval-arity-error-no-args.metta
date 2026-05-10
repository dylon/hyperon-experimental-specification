; §06.4 — eval with no args raises an arity error.
!(case (eval)
  (((Error $a $c) caught)
   ($_ other)))
