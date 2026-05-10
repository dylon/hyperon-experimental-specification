; spec-3.0 §8.7.6a — type synthesis enumerates alternatives
; left-to-right. With two function-type alternatives for `op`, both
; should produce results, but the order of error atoms (when applicable)
; must follow the left-to-right traversal.
(: op (-> Number Number))
(: op (-> String String))
!(op 42)
!(op "hello")
