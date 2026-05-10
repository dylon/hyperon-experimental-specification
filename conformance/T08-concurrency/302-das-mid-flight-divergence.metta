; spec-3.0.5 §17.4 (mid-flight clause), §21.3.1.4 — without a
; preceding `das-barrier!`, replicas observe pre-convergent state.
; The query result multiset MAY be any subset of in-flight
; mutations, including the empty set. The test is conformant if
; ANY admissible multiset is observed (expected_outcome: any-of).
;
; Skipped on non-DAS targets via das_replica_state: mid-flight
; (harness.py:180-186).
!(import! &self das)
!(bind! &das (new-das! 0.0.0.0:42000-42999 0.0.0.0:40002))
!(add-atom &das (foo 1))
!(add-atom &das (foo 2))
!(match &das (foo $x) $x)
