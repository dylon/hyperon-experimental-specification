; Test: %Undefined% acts as a type-match wildcard; it unifies with any type.
; Spec: §08.5.1 — TMATCH-UNDEF-LEFT / TMATCH-UNDEF-RIGHT.
; %Undefined% ≈ᵀ Number succeeds with empty bindings.
; %Undefined% ≈ᵀ (Fn A B) also succeeds.
!(match-types %Undefined% Number ok error)
!(match-types Number %Undefined% ok error)
!(match-types %Undefined% (-> A B) ok error)
!(match-types (-> A B) %Undefined% ok error)
