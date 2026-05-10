(= (len ()) 0)
(= (len ($h $t)) (+ 1 (len ($t))))
; Note: simplified list model
(= (length ()) 0)
(= (length (cons $h $t)) (+ 1 (length $t)))
!(length (cons 1 (cons 2 (cons 3 ()))))
