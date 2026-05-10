; §21.5 S-READ — many readers reading concurrently with one
; writer must each observe one of the legal pre/post states.
!(import! &self concurrency)
!(let* (($s (new-state 0))
        ($w (spawn! (change-state! $s 1)))
        ($r1 (spawn! (get-state $s)))
        ($r2 (spawn! (get-state $s)))
        ($_  (await! $w))
        ($v1 (await! $r1))
        ($v2 (await! $r2)))
  (and (or (== $v1 0) (== $v1 1))
       (or (== $v2 0) (== $v2 1))))
