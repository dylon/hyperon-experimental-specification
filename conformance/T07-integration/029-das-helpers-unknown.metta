; Test: das-helpers! with an unknown helper-name produces a "Helper
; function <name> not found" Error. Confirms the spec-3.0.5 §17.4
; correction: unknown sub-ops yield Error, NOT NotReducible (HE
; behaviour at das.rs:603-608).
; Spec: §17.4 (das-helpers! sub-op catalog), §E.9.2(BB).
!(import! &self das)
!(das-helpers! unknown-helper 1)
