; §21.6 — conjunctive query under concurrent insertion must
; observe a consistent snapshot of the matched binding.
!(import! &self concurrency)
!(let* (($space (new-space))
        ($_  (add-atom $space (parent alice bob)))
        ($w  (spawn! (add-atom $space (parent bob carol))))
        ($q  (match $space (, (parent alice $x) (parent $x $y)) ($x $y)))
        ($__ (await! $w)))
  $q)
