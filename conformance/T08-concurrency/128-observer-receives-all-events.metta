; §21.11 — an observer attached to a space sees every add-atom
; event from the writer thread (no missed events).
!(import! &self concurrency)
!(let* (($space (new-space))
        ($obs   (new-state 0))
        ($_     (add-observer! $space (chain $atom $_ (change-state! $obs (+ (get-state $obs) 1)))))
        ($t1    (spawn! (add-atom $space a)))
        ($t2    (spawn! (add-atom $space b)))
        ($_1    (await! $t1))
        ($_2    (await! $t2)))
  (get-state $obs))
