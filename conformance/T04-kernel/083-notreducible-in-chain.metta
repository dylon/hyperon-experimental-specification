; Test: NotReducible propagates through chain as a value; the outer
; chain continues normally with the variable bound to NotReducible.
; Spec: §06.6.6 — chain does not short-circuit on NotReducible.
!(chain NotReducible $x (wrapped $x))
