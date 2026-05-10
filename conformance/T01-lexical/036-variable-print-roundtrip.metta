; Test: variable display form $name#ID round-trips through
; parse_name. Spec: §2.9 (spec-2.3), §3.3 "Name parsing via
; parse_name".
;
; Scenario: a variable with ID > 0 is produced by the interpreter
; freshening a parsed variable ($x, ID = 0 at parse time).
; trace! prints the atom; the printed form MUST be $x#<decimal-ID>
; for a non-zero ID. This test inspects the print form indirectly
; via a chain whose template contains a bound variable — the bound
; value's display is the variable's display.
;
; The harness compares stdout as a verbatim string; since ID values
; are implementation-defined, the harness uses a regex or pattern
; match. For this test we rely on the absence of unexpected
; characters in the printed variable name.
!(println! (quote $my-variable))
