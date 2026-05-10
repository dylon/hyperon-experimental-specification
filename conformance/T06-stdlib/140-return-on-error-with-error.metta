; §11 — return-on-error short-circuits on an Error first argument,
; wrapping it in a `(return ...)` form for the enclosing function.
!(return-on-error (Error foo BadType) 99)
