; spec-3.0.5 §17.4, §21.3.1 — DAS single-replica baseline.
; A single-replica configuration trivially satisfies L-SPACE: the
; replica's local atom-set IS the global state. add-atom followed
; by match returns the inserted atom. No barrier needed.
;
; Requires: `das` feature and a reachable DAS service. On
; implementations declaring the `das` feature without a service the
; test surfaces a network Error and the harness records `fail`
; (acceptable; this is a smoke test for service connectivity, not a
; correctness guarantee in the absence of network infrastructure).
;
; Skipped on targets that do not provide the `das` feature
; (harness.py:168-174).
!(import! &self das)
!(bind! &das (new-das! 0.0.0.0:42000-42999 0.0.0.0:40002))
!(add-atom &das (foo 42))
!(match &das (foo $x) $x)
