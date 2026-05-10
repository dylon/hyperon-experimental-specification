; §12 — pipeline: filter then fold
!(let* (($evens (filter-atom (1 2 3 4 5 6) $x (== 0 (% $x 2))))
        ($sum   (foldl-atom $evens 0 + $a $b)))
  $sum)
