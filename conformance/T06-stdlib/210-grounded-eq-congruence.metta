; spec-3.0 §18.6.0 — grounded eq_gnd is a congruence. The Number type
; demonstrates the cross-variant promotion (Integer/Float) that
; satisfies all five congruence requirements (reflexive, symmetric,
; transitive, compatible-with-match, compatible-with-serialize).
!(== 1 1.0)
!(== 1.0 1)
!(== 1 1)
!(== 1.0 1.0)
