; §21.4 MT-SNAPSHOT — readers see a consistent snapshot
; throughout their query, regardless of concurrent writes.
!(import! &self concurrency)
!(let* (($space (new-space))
        ($_  (add-atom $space (item 1)))
        ($_2 (add-atom $space (item 2)))
        ($r  (spawn! (match $space (item $x) $x)))
        ($w  (spawn! (add-atom $space (item 99))))
        ($vs (await! $r))
        ($__ (await! $w)))
  vs-counted)
