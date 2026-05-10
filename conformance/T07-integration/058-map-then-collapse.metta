; §12/§11 — map a fn over a list then collapse the result
!(collapse (map-atom (1 2 3) (lambda $x (* $x $x))))
