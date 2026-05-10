; §5.4.1, §21.3.1 — DistributedSpace is a subtype of SpaceType.
; A single-replica DAS should be indistinguishable from a
; linearizable space. This test exercises only the type-check
; aspect; eventual-consistency tests require multi-replica
; fixtures beyond the scope of the standard T08 harness.
!(import! &self das)
!(let (($s (new-das! localhost))) (get-type $s))
