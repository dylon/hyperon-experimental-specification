; Test: new-state, get-state, change-state!
; Spec: §14.5
!(bind! &s (new-state 5))
!(get-state &s)
!(change-state! &s 42)
!(get-state &s)
