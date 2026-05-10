; §21.13.4 — three-way CAS race: exactly one wins, the others
; observe failure (False) and the cell holds the winner's value.
!(import! &self concurrency)
!(let* (($s  (new-state 0))
        ($t1 (spawn! (compare-and-swap-state! $s 0 11)))
        ($t2 (spawn! (compare-and-swap-state! $s 0 22)))
        ($t3 (spawn! (compare-and-swap-state! $s 0 33)))
        ($r1 (await! $t1))
        ($r2 (await! $t2))
        ($r3 (await! $t3))
        ($v  (get-state $s)))
  (and (or (== $v 11) (or (== $v 22) (== $v 33)))
       (== (+ (if $r1 1 0) (+ (if $r2 1 0) (if $r3 1 0))) 1)))
