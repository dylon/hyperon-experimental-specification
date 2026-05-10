; Spec: §21.13.3 await-barrier!
; Thread A writes to a state cell, then signals via another cell.
; Thread B spins on the signal, calls await-barrier!, then reads the
; first cell. After the barrier, the first cell's write MUST be visible.
!(import! &self concurrency)
!(let* (($data (new-state 0))
        ($sig  (new-state 0))
        ($a    (spawn! (let* (($_ (change-state! $data 99))
                              ($__ (change-state! $sig 1)))
                         ())))
        ($b    (spawn! (let* (($_ (chain (loop-until-state $sig 1) $r $r))
                              ($__ (await-barrier!)))
                         (get-state $data))))
        ($_    (await! $a))
        ($r    (await! $b)))
  $r)
