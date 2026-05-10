; Peano arithmetic: define Z and S, then addition
(: Z Nat)
(: S (-> Nat Nat))
(= (add Z $n) $n)
(= (add (S $m) $n) (S (add $m $n)))
!(add (S (S Z)) (S Z))
