; §5.8 — add-atom on a space makes the atom queryable. This is the
; observable consequence of observer-order rule §5.8.1: after a
; synchronous add-atom returns, the atom IS in the space.
(bind! &s (new-space))
!(add-atom &s (foo 42))
!(match &s (foo $x) $x)
