; Test: SUB-ARROW — arrow-to-arrow subtyping with contravariant args,
; covariant return.
; Spec: §08.4 SUB-ARROW.
; Kernel/Core: OPTIONAL (implementations MAY use nominal match_types only).
; Full profile: REQUIRED.
;
; Setup: Animal <: Dog (contravariant arg accepts a narrower type).
;        Black <: Color (covariant return produces a narrower type).
; Then: (-> Animal Black) should be a subtype of (-> Dog Color).
;
; HE does NOT currently implement full SUB-ARROW; conformance is Kernel/Core
; by default. This test is primarily for Full-profile implementations.
(:< Dog Animal)
(:< Black Color)
(: f (-> Animal Black))
!(get-type f)
