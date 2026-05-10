; spec-3.0 §3.3.2 — cross-thread variable allocation order is
; non-observable. Under sub-profile ST, this test trivially passes.
; Under MT-Shared/MT-Partitioned, two threads concurrently allocate
; fresh variables and the resulting α-normalized output is
; deterministic.
!(get-type $a)
