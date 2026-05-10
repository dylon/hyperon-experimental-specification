; Test: custom matchers produce identical BindingsSet on α-equivalent
; inputs. Spec: §4.1.1 determinism clause (spec-2.3 revision),
; §4.3.3 non-deterministic custom grounded matching.
;
; Scenario: match a Number grounded atom against two variable atoms
; that have the same name but potentially different IDs after
; interpreter freshening. The custom matcher for Number MUST yield
; the same BindingsSet (modulo α) both times.
!(match-types Number $x $x (alpha-1))
!(match-types Number $x $x (alpha-2))
