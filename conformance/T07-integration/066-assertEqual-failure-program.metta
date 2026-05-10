; §15 — assertEqual on disagreeing args returns an Error atom.
!(case (assertEqual (+ 1 1) 3)
  (((Error $a $c) caught)
   ($_ other)))
