; Test: register-module! takes a single path argument
; Spec: §9.12
; This test exercises the 1-argument form (the 4-argument form does not exist).
; We expect register-module! with a non-string argument to raise an error.
!(register-module! 42)
