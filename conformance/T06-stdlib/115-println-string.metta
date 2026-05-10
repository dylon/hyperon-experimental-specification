; Test: println! strips surrounding quotes for Str atoms.
; Spec: §16.1.3, §15.3 — println! uses atom_to_string, which returns
; the raw content of Str atoms without surrounding quotes.

!(println! "Hello, world")
