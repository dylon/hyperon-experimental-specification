; Test: Empty is an ordinary symbol atom that can be added to a space,
; matched, and observed. It is only filtered at specific kernel positions
; (top-level directive result and collapse-bind alternative).
; Spec: §06.2.1 — special control atoms as data values.
!(bind! &s (new-space))
!(add-atom &s Empty)
!(add-atom &s (foo))
!(match &s Empty $x)
!(match &s $y $y)
