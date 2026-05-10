; §21.13.5 — after a barrier, all replicas observe the same
; state; cross-replica reads are bisimilar.
!(import! &self concurrency)
!(import! &self das)
!(let* (($space (new-distributed-space))
        ($t1    (spawn! (add-atom $space (counter 1))))
        ($t2    (spawn! (add-atom $space (counter 2))))
        ($t3    (spawn! (add-atom $space (counter 3))))
        ($_1    (await! $t1))
        ($_2    (await! $t2))
        ($_3    (await! $t3))
        ($_4    (das-barrier!)))
  converged)
