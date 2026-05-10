; Test: seeded RNG determinism — two back-to-back calls with the same
; seed produce the same first random value (implementation-independent
; property; does not pin to a specific algorithm or value).
; Spec: §17.1
!(import! &self random)
!(let* (($g1 (new-random-generator 42))
        ($g2 (new-random-generator 42))
        ($v1 (random-int $g1 0 1000))
        ($v2 (random-int $g2 0 1000)))
  (== $v1 $v2))
