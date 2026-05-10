; §08/§11 — a type error wrapped in case lets the program recover.
!(case (+ 1 "x")
  (((Error $a $c) recovered)
   ($_ ok)))
