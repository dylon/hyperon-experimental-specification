; §C.7c — random-int with [start, end) where start ≥ end raises
; (Error (random-int rng s e) RangeIsEmpty). The runtime RandomGenerator
; address is non-deterministic, so we use `case` to match the error
; code symbolically.
!(import! &self random)
!(case (random-int &rng 5 5)
  (((Error $sym RangeIsEmpty) is-range-empty)
   ($_ other)))
