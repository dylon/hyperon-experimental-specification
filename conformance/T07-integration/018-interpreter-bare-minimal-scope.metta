; Test: pragma! interpreter bare-minimal affects only the top-level
; dispatch of eval directives; nested (metta ...) calls still use
; the full interpreter.
; Spec: §09.8.1 interpreter pragma, §10.4.1 runner-level recognition.
;
; With bare-minimal, the runner dispatches eval directives directly to
; the kernel (eval ...) without type-driven pre-processing, so mixed-type
; arguments to Number operations pass through without error checking.
!(pragma! interpreter bare-minimal)
!(+ 1 2)
!(pragma! interpreter auto)
!(+ 1 2)
