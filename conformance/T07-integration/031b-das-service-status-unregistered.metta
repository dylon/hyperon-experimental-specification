; Test: das-service-status! after new-das! initialises the
; ServiceBusSingleton produces "ServiceNotRegistered: <name>" for an
; unknown service. Exercises HE's das.rs:310-313
; ServiceNotRegistered branch.
;
; Requires: `das` feature AND ability to bind a socket in the
; configured port range (network-light per §E.9.2(DD)).
;
; Spec: §17.4 (das-service-status!), §C.7f (ServiceNotRegistered),
;       §E.9.2(DD) (new-das! is eager).
; spec-3.0.6: das-service-status! arity is 1, not 2 — no &das.
!(import! &self das)
!(bind! &das (new-das! 0.0.0.0:42000-42999 0.0.0.0:40002))
!(das-service-status! nonexistent-service)
