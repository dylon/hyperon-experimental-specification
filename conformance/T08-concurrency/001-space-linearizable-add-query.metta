; Spec: §21.3 L-SPACE
; Two threads each add an atom to a shared space, then both query it.
; Each thread observes a state consistent with some linearization
; of the four operations.
!(import! &self concurrency)
!(let* (($s (new-space))
        ($t1 (spawn! (let* (($_ (add-atom $s X))) (collapse (match $s $a $a)))))
        ($t2 (spawn! (let* (($_ (add-atom $s Y))) (collapse (match $s $a $a)))))
        ($r1 (await! $t1))
        ($r2 (await! $t2)))
  (size-atom (union-atom $r1 $r2)))
