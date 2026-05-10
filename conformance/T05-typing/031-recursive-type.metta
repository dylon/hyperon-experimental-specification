(: List (-> Type Type))
(: cons (-> $t (List $t) (List $t)))
(: nil (List $t))
!(get-type (cons 1 nil))
