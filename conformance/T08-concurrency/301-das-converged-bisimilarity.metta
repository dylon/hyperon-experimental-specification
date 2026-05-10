; spec-3.0.5 §21.13.5 — `das-barrier!` establishes cross-replica
; happens-before. After a successful barrier, every replica reflects
; every mutation issued before the barrier (§21.3.1.4 clause 5,
; §21.3.1.5 DAS-CONVERGENCE). The query result multiset is then
; deterministic across replicas.
;
; HE 0.2.10 does NOT register `das-barrier!` (das.rs:67-122). This
; test is listed in conformance/profile-full.yaml's expected_failures
; against HE; the harness reports `expected_failure` rather than
; `fail`. §E.9.2(V).
!(import! &self das)
!(bind! &das (new-das! 0.0.0.0:42000-42999 0.0.0.0:40002))
!(add-atom &das (foo 1))
!(add-atom &das (foo 2))
!(das-barrier! &das)
!(match &das (foo $x) $x)
