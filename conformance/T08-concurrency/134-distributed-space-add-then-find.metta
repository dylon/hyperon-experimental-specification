; §21.13 — DistributedSpace round-trip: add-atom then match
; across replicas after a barrier.
!(import! &self concurrency)
!(import! &self das)
!(let* (($space (new-distributed-space))
        ($_  (add-atom $space (fact key1 val1)))
        ($_b (das-barrier!))
        ($r  (match $space (fact key1 $v) $v)))
  $r)
