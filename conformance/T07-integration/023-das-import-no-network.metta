; Test: das module is importable when the das feature is enabled.
; The actual DAS network call surfaces an Error atom if no network is
; available — this test verifies the import itself succeeds.
; Spec: §17.4
!(import! &self das)
