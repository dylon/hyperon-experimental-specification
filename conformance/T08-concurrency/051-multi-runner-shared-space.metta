; Spec: §21.6 E-RUNNER + §21.10 MOD-SHARED-CACHE
; Two runners share one space via the harness; each runner adds
; some atoms and queries. Each must observe linearizable state.
; This test exercises the harness "two-runner" mode, not spawn!.
; The MeTTa source itself is single-runner; the harness invokes the
; same source in two parallel runners with a shared space binding.
!(add-atom &shared (label-from-runner-A))
!(collapse (match &shared $a $a))
