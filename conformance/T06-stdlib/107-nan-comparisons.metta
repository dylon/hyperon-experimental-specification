; Test: All NaN comparisons return False (IEEE 754 unordered).
; Spec: §13.3, §13.5.2 NaN comparison table.
; NaN is produced by (/ 0.0 0.0).
!(let $nan (/ 0.0 0.0) (== $nan $nan))
!(let $nan (/ 0.0 0.0) (< $nan 1.0))
!(let $nan (/ 0.0 0.0) (> $nan 1.0))
!(let $nan (/ 0.0 0.0) (<= $nan 1.0))
!(let $nan (/ 0.0 0.0) (>= $nan 1.0))
!(let $nan (/ 0.0 0.0) (isnan-math $nan))
