; Spec: §21.10 MOD-SHARED-CACHE
; Two runners concurrently import the same module. The shared cache
; MUST resolve both imports to the same module instance — verified by
; the harness checking the loaded module count is exactly 1.
; This test is harness-driven; the MeTTa body is symbolic.
!(import! &self some-module-shared)
