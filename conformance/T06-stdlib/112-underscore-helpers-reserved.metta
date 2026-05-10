; §11.0.1, §B.5.1 — underscore-prefixed stdlib helpers are reserved.
; A user defining (= (_my-helper) 42) creates a user-scoped equation;
; this test asserts the user's definition is reachable via eval (the
; reservation is a MUST-NOT for users, but if they do, their equation
; is still in the user's module's space and returns their value).
(= (_my-helper) 42)
!(_my-helper)
