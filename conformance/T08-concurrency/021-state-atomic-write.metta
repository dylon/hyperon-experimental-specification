; Spec: §21.5 S-WRITE
; Two threads each call change-state! on the same cell with a constant.
; The final state MUST be one of the two written values (no torn write).
!(import! &self concurrency)
!(let* (($s (new-state 0))
        ($t1 (spawn! (change-state! $s 1)))
        ($t2 (spawn! (change-state! $s 2)))
        ($_  (await! $t1))
        ($__ (await! $t2)))
  (get-state $s))
