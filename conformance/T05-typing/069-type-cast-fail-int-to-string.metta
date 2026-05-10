; §08.5 — type cast fail int to string
!(case (type-cast 1 String &self)
  (((Error $a $c) caught)
   ($_ other)))
