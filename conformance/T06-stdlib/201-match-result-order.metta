; spec-3.0 §5.10.1 — match results follow space insertion order.
!(bind! &s (new-space))
!(add-atom &s (kv k1 v1))
!(add-atom &s (kv k2 v2))
!(add-atom &s (kv k3 v3))
!(match &s (kv $k $v) ($k $v))
