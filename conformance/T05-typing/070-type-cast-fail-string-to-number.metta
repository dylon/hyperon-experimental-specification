; §08.5 — type cast fail string to number
!(case (type-cast "x" Number &self)
  (((Error $a $c) caught)
   ($_ other)))
