; §06.6 — chain evaluates the first arg then binds it before the body.
!(chain (+ 1 2) $x (* $x 10))
