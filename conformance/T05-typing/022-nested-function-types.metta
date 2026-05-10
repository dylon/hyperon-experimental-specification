(: apply (-> (-> $a $b) $a $b))
(= (apply $f $x) ($f $x))
!(apply (lambda (+ 1 _)) 5)
