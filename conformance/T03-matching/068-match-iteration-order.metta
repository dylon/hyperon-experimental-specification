; spec-3.0 §5.10.1 — match enumerates results in space insertion order.
!(bind! &s (new-space))
!(add-atom &s (item 1))
!(add-atom &s (item 2))
!(add-atom &s (item 3))
!(match &s (item $x) $x)
