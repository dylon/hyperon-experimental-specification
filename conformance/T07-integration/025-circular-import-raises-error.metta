; §9.3, §C.7i, §E.9.2(G) — circular-import detection. HE 0.2.10 does
; not implement this (hangs or stack-overflows on cycles); conforming
; non-HE implementations must raise (Error (import! ...) CircularImport).
; This test is tagged expected-failure for HE.
!(import! &self self:module-a)
