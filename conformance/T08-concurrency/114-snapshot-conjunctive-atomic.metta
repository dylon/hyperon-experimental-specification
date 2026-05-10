; §21.4 MT-SNAPSHOT — under sub-profile MT-Snapshot, a conjunctive
; query linearises atomically. A concurrent mutation between
; sub-queries cannot be observed as a torn read.
!(import! &self concurrency)
!(let* (($s (new-space))
        ($_ (add-atom $s (a 1)))
        ($_ (add-atom $s (b 1)))
        ($t1 (spawn! (match $s (, (a $x) (b $x)) $x)))
        ($t2 (spawn! (let* (($_ (remove-atom $s (a 1))))
                           (add-atom $s (a 2)))))
        ($r1 (await! $t1))
        ($_ (await! $t2)))
  $r1)
