; §5.8.1 — FIFO per-observer, per-space. Atoms added sequentially
; must be visible in order.
(bind! &s (new-space))
!(add-atom &s (step 1))
!(add-atom &s (step 2))
!(add-atom &s (step 3))
!(match &s (step $x) $x)
