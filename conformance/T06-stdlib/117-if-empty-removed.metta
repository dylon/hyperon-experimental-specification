; Test: `if-empty` is NOT a reserved stdlib operation (spec-2.2: T1.5).
; Invoking it returns NotReducible because no equation is defined.
; Spec: §11.7 — if-empty removed; use `if-equal $x Empty ...` instead.

!(if-empty Empty yes no)
