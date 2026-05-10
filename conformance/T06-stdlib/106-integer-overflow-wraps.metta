; Test: Integer arithmetic on i64 wraps silently on overflow.
; Spec: §13.2, §C.7g — two's-complement wrap-around; no Error atom.
!(+ 9223372036854775807 1)
!(- -9223372036854775808 1)
!(* 4611686018427387904 2)
