; §21.5 S-WRITE — concurrent writes; final value must be one of
; the two written constants (no torn write).
!(import! &self concurrency)
!(let* (($s (new-state 0))
        ($t1 (spawn! (change-state! $s 10)))
        ($t2 (spawn! (change-state! $s 20)))
        ($_  (await! $t1))
        ($__ (await! $t2)))
  (get-state $s))
