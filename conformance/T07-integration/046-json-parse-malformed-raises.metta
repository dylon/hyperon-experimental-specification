; §17.3 — json-parse on malformed input must raise an error.
; Test gates on the json feature flag.
!(import! &self json)
!(case (json-parse "not-json")
  (((Error $a $c) caught-malformed)
   ($_ other)))
