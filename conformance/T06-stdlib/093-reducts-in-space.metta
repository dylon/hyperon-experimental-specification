!(bind! &rs (new-space))
!(add-reducts &rs ((+ 1 2) (* 3 4)))
!(match &rs $x $x)
