; Test: das-service-status! before any new-das! call surfaces a
; "ServiceBusSingleton not initialized!" Error. Exercises HE's
; ServiceBusSingleton::get_instance() failure path
; (service_bus_singleton.rs:51-58, das.rs:280-287). Genuinely
; network-free: no socket binding occurs because new-das! is not
; invoked.
;
; Spec: §17.4 (das-service-status!), §E.9.2(DD) (new-das! eagerness).
; spec-3.0.6: arity is 1 (service-name Symbol), not 2 — no &das.
!(import! &self das)
!(das-service-status! nonexistent-service)
