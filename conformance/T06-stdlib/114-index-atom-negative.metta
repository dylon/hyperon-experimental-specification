; Test: negative index to index-atom is out-of-bounds, NOT wrap-around.
; Spec: §12.4 — negative indices are treated as out-of-bounds per
; HE's `Into::<i64>::into(index) as usize` cast behaviour. Earlier
; drafts claimed wrap-around; corrected in spec-2.2.

!(index-atom (a b c) -1)
