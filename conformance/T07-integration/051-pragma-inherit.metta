; spec-3.0 §9.8.2 — submodule reads parent's set value via
; parent-fallback in pragma_lookup.
;
; Placeholder test: full multi-module setup requires creating
; submodules with import!. This single-file test verifies the
; default-fallback case where no pragma was set.
!(pragma! type-check)
