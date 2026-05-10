; §18 — small program: chained let* + arithmetic
!(let* (($a 1)
        ($b 2)
        ($c (+ $a $b))
        ($d (* $c 10)))
  $d)
