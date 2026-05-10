; §06.4 — nested eval is not auto-reduced; the inner eval stays
; a value at top level.
!(eval (eval 5))
