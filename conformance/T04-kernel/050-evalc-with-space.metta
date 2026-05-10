!(bind! &s (new-space))
!(add-atom &s (= (bar) 42))
!(evalc (bar) &s)
