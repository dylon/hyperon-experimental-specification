; §18 — small program combining types and conditional logic
(: classify (-> Number Symbol))
(= (classify $n) (if (== $n 0) zero (if (> $n 0) positive negative)))
!(classify 5)
!(classify 0)
!(classify -3)
