; §21.13.5 — await-barrier! ensures all prior writes are visible
; before subsequent reads.
!(import! &self concurrency)
!(let* (($s (new-state 0))
        ($t1 (spawn! (change-state! $s 5)))
        ($t2 (spawn! (change-state! $s 5)))
        ($_  (await! $t1))
        ($__ (await! $t2))
        ($___ (await-barrier!)))
  (get-state $s))
