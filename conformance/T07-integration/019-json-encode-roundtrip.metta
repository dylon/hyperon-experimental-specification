; Test: json-encode followed by json-decode round-trips a Number atom.
; Spec: §17.3
!(import! &self json)
!(json-decode (json-encode 42))
