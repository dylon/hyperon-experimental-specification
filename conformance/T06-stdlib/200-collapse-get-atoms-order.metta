; spec-3.0 §5.10.1 — `(collapse (get-atoms &self))` produces atoms in
; add-order. The collapse tuple form preserves the underlying iteration
; order.
!(add-atom &self a1)
!(add-atom &self a2)
!(add-atom &self a3)
!(collapse (get-atoms &self))
