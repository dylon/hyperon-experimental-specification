(= (test $v) (if (> $v 2) True False))
!(filter-atom (1 2 3 4) $v (test $v))
