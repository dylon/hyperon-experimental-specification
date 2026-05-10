; Test: das-set-param! on an unrecognized parameter key produces an
; Error with the message "DAS Param '<key>' does not exist". Reaches
; the error path WITHOUT requiring new-das! to run: the unknown-key
; check at das.rs:357-361 runs against the in-process default
; Properties table populated by Properties::default(); no
; ServiceBusSingleton init is needed.
;
; Spec: §17.4 (das-set-param!), §C.7k (BadDasParam), §E.9.2(Y).
; spec-3.0.6: arity is 1 (the (key value) Expression), not 2 — no &das.
!(import! &self das)
!(das-set-param! (nonexistent_key 42))
