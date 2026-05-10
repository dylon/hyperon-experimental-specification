; §11 — nested let* shadows outer bindings cleanly
!(let* (($x 1) ($y (let* (($x 99)) (+ $x 1)))) (+ $x $y))
