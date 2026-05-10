; spec-3.0 §5.10.1 — remove-atom vacates a timestamp; remaining atoms
; preserve insertion order on the remainder.
!(bind! &s (new-space))
!(add-atom &s w)
!(add-atom &s x)
!(add-atom &s y)
!(add-atom &s z)
!(remove-atom &s x)
!(get-atoms &s)
