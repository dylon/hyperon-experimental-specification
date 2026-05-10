!(bind! &a (new-space))
!(add-atom &a (data 1))
!(match &a (data $x) $x)
