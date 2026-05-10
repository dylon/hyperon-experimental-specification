; §2.1.1, §A.11 — unbalanced paren yields ErrorGroup at correct byte
; offset with is_complete=false. At the atom level, this is a parse
; error. This test asserts the atom-level failure; parse-tree details
; are inspected by Full-profile-specific tooling and are not observable
; in the .expected.yaml schema for Kernel profile.
(foo
