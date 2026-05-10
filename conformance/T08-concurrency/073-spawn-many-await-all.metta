; §21.7 — fairness: all spawned tasks eventually run and their
; results are obtainable via await!.
!(import! &self concurrency)
!(let* (($t1 (spawn! 1))
        ($t2 (spawn! 2))
        ($t3 (spawn! 3))
        ($v1 (await! $t1))
        ($v2 (await! $t2))
        ($v3 (await! $t3)))
  (+ $v1 (+ $v2 $v3)))
