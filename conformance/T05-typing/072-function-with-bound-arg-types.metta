; §08 — function with bound arg types
(: g (-> Number Bool Bool))
(= (g $n $b) (and $b (> $n 0)))
!(g 5 True)
