(= (map-f () $f) ())
(= (map-f ($h $t) $f) (cons-atom ($f $h) (map-f $t $f)))
!(map-f (1 2 3) (lambda $x (* 2 $x)))
