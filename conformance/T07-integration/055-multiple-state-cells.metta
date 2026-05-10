; §11/§14 — multiple independent state cells.
!(let* (($a (new-state 1))
        ($b (new-state 2))
        ($_ (change-state! $a 10))
        ($__ (change-state! $b 20)))
  (+ (get-state $a) (get-state $b)))
