; §C.7d — IncorrectArgument is raised when an arithmetic operation
; receives a non-Number argument. HE 0.2.10 emits BadArgType instead
; (§E.9.2 divergence); test is gated for code-atom-only matching.
!(case (+ 1 "two")
  (((Error $sym IncorrectArgument) caught-incorrect-argument)
   ((Error $a (BadArgType $x $y $z)) caught-bad-arg-type-divergence)
   ($_ other)))
