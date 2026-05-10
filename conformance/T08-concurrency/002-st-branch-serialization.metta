; Test: sub-profile ST branch-serialization rule. Spec: §5.6.1
; (spec-2.3), §19.1.3 ST clause.
;
; Scenario: two non-deterministic branches each add a distinguished
; atom to a shared space. The branch-serialization rule guarantees
; the mutations are NOT interleaved: either all of branch A's
; mutations precede branch B's, or vice versa. The specific choice
; is implementation-defined but the NON-INTERLEAVING is normative.
;
; The test adds (MARK A1), (MARK A2) from branch A and (MARK B1),
; (MARK B2) from branch B. Either sequence [A1, A2, B1, B2] or
; [B1, B2, A1, A2] is conforming. An interleaved sequence such as
; [A1, B1, A2, B2] is NOT.
!(superpose ((chain (add-atom &self (MARK A1)) $_
             (add-atom &self (MARK A2)))
             (chain (add-atom &self (MARK B1)) $_
             (add-atom &self (MARK B2)))))
!(match &self (MARK $x) $x)
