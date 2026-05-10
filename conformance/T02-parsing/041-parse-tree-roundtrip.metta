; §2.1.1 — parse-tree round-trip invariant. A source with comments,
; whitespace, and nested expressions must produce atoms that are the
; same after parsing as they are in source. Comments are discarded
; at the atom level but preserved in the parse tree (Full profile).
; This test asserts the atom-level outcome (Kernel profile).
; hello
(= (fac $n) (* $n (fac (- $n 1))))
; arity test
!(fac 0)
