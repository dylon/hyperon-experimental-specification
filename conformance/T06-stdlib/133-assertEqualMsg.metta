; §15.3 — assertEqualMsg behaves like assertEqual with a custom message
; on failure (success path returns Unit silently).
!(assertEqualMsg (+ 1 1) 2 "addition works")
