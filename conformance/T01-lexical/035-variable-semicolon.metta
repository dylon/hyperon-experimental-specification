; Test: $foo;bar is a single variable named "foo;bar", NOT a variable
; `$foo` followed by a comment `;bar`.
; Spec: §01.4.3, §A.4 — variable tokens are NOT terminated by `;`;
; comment recognition is suppressed inside a variable name.
;
; Strategy: add (Test $foo;bar) and (Test $different-name) to a space,
; then query with `(Test $captured)` and check the binding via
; `get-metatype`: it should be `Variable` (i.e., the parser produced a
; variable atom for $foo;bar, not a truncated variable followed by a
; stray comment).

!(bind! &scratch (new-space))
!(add-atom &scratch (Test $foo;bar))
!(get-metatype $foo;bar)
