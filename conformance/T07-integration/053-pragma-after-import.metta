; spec-3.0 §9.8.2 — import does not leak pragmas into importer.
;
; Placeholder test: importing a module that internally sets a pragma
; MUST NOT change the importing module's pragma table. Full multi-
; module setup requires a side module file; this single-file
; placeholder verifies the read-default behaviour after no pragma
; has been set.
!(pragma! interpreter)
