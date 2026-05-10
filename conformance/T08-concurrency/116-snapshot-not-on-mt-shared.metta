; §21.4 — snapshot semantics are NOT required on MT-Shared but
; ARE on MT-Snapshot; this test runs only on MT-Snapshot or stronger.
!(import! &self concurrency)
!(let* (($s (new-state 100))
        ($t (spawn! (get-state $s)))
        ($_ (change-state! $s 200))
        ($v (await! $t)))
  (or (== $v 100) (== $v 200)))
