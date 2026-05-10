; §12 — cons-atom + decons-atom roundtrip preserves structure
!(let* (($lst (cons-atom 1 (2 3 4)))
        ($d   (decons-atom $lst)))
  $d)
