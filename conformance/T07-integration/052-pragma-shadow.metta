; spec-3.0 §9.8.2 — submodule overrides parent's pragma; sibling
; submodule unaffected.
;
; Placeholder test: full sibling-module exercise requires multiple
; import! directives. This single-file test verifies the trivial case
; where setting a pragma overrides any prior value.
!(pragma! max-stack-depth 100)
!(pragma! max-stack-depth 200)
!(pragma! max-stack-depth)
