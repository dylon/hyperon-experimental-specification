; Test: pow-math with too-large integer exponent produces a runtime Error
; Spec: §13.5, §C.9
!(pow-math 2 99999999999999999999)
