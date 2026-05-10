; spec-3.0.4 §1.3: comment terminator is LF (U+000A) only.
; CRLF works because LF terminates correctly. Bare CR does not
; terminate (consumed as comment text). This test verifies the
; happy path: LF correctly terminates the comment, leaving the
; following expression to be parsed.
; following-comment-then-expression
!(unify foo foo terminated not-terminated)
