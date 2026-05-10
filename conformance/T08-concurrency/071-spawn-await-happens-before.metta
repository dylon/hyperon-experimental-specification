; Spec: §21.13.2 await! establishes happens-before
; The child writes to a shared cell; the parent awaits and then reads.
; Per §21.1 clause iv, the parent MUST observe the child's write.
!(import! &self concurrency)
!(let* (($s (new-state 0))
        ($t (spawn! (change-state! $s 42)))
        ($_ (await! $t)))
  (get-state $s))
