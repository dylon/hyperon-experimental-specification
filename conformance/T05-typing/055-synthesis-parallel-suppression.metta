; spec-3.0 §8.7.6b — parallel type synthesis is permitted iff
; intermediate observable errors are suppressed. This test is the
; success case where ONE alternative type-checks; intermediate failure
; from the other alternative MUST NOT surface as an Error atom.
(: choose (-> Number Bool))
(: choose (-> String Bool))
!(choose 42)
