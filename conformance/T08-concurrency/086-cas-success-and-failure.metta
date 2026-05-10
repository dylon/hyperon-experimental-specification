; Spec: §21.13.4 compare-and-swap-state!
; Two threads each attempt a CAS from 0 to a distinct value.
; Exactly one MUST succeed; the other MUST fail (return False).
!(import! &self concurrency)
!(let* (($s  (new-state 0))
        ($t1 (spawn! (compare-and-swap-state! $s 0 1)))
        ($t2 (spawn! (compare-and-swap-state! $s 0 2)))
        ($r1 (await! $t1))
        ($r2 (await! $t2)))
  (and (or (and $r1 (not $r2)) (and (not $r1) $r2))
       (or (== (get-state $s) 1) (== (get-state $s) 2))))
