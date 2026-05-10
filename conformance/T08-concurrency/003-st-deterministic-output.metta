; §21.2 — ST execution is deterministic; single-threaded change-state! must produce a single, predictable result.
!(import! &self concurrency)
!(let* (($s (new-state 0))
        ($_ (change-state! $s 7)))
  (get-state $s))
