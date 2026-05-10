; spec-3.0 §5.10.1 — replace moves the replacement atom to the end of
; iteration order (semantically: remove old + add new with fresh
; timestamp).
!(bind! &s (new-space))
!(add-atom &s a)
!(add-atom &s b)
!(add-atom &s c)
!(remove-atom &s b)
!(add-atom &s b)
!(get-atoms &s)
