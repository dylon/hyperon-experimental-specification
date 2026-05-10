; Test: dict-space + get-keys / get-value round-trip.
; Spec: §17.3
!(import! &self json)
!(get-value (dict-space ((alpha 1) (beta 2))) alpha)
!(get-value (dict-space ((alpha 1) (beta 2))) beta)
