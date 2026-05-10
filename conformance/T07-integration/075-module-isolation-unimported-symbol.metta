; §09 — a symbol from a non-imported module is not in scope
!(case foo-from-other-mod
  ((foo-from-other-mod found-it)
   ($_ not-imported)))
