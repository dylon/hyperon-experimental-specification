; §C.10 — (: ErrorDescription Type) MUST be in scope after stdlib
; import. HE 0.2.10 omits this declaration (§E.9.2 item K); this
; test is tagged expected-failure for HE.
!(get-type ErrorDescription)
