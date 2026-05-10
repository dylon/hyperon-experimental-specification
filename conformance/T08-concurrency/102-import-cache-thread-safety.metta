; §21.10 — concurrent import of the same module must yield a
; single cached module space; the post-import counter increments by 4.
!(import! &self concurrency)
!(let* (($t1 (spawn! (import! &self stdlib)))
        ($t2 (spawn! (import! &self stdlib)))
        ($t3 (spawn! (import! &self stdlib)))
        ($t4 (spawn! (import! &self stdlib)))
        ($_1 (await! $t1))
        ($_2 (await! $t2))
        ($_3 (await! $t3))
        ($_4 (await! $t4)))
  imported)
