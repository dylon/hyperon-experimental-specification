; §21.7 — happens-before: a value computed in a spawned task and
; obtained via await! must be visible to the parent.
!(import! &self concurrency)
!(let* (($t (spawn! (+ 21 21)))
        ($v (await! $t)))
  $v)
