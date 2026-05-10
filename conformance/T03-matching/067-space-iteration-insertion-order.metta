; spec-3.0 §5.10.1 — get-atoms enumerates atoms in insertion order.
!(bind! &s (new-space))
!(add-atom &s alpha)
!(add-atom &s beta)
!(add-atom &s gamma)
!(get-atoms &s)
