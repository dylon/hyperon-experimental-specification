!(bind! &s (new-space))
!(add-atom &s (foo 1))
!(match &s (foo $x) $x)
