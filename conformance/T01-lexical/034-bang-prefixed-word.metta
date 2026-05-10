; Test: !foo at top level is a single SYMBOL, not an eval directive.
; Spec: §01.4.5, §02.3.1 — `!` recognition is runner-level exact-equality
; against EXEC_SYMBOL; `!foo` (no whitespace) is the single symbol `!foo`
; added to the space.
;
; Strategy: add `!foo` to a scratch space, then match the space to
; retrieve it. If HE treated `!foo` as eval, the symbol `foo` would be
; evaluated (yielding NotReducible since no equation is present) and
; nothing would appear in the space as an atom literally named `!foo`.

!(bind! &scratch (new-space))
!(add-atom &scratch !foo)
!(match &scratch $x $x)
