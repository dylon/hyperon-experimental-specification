; Test: bare $ (sigil alone) is a legal variable-atom with empty name.
; Two textual $ tokens in the same expression parse as distinct variables
; (at parse time they both have ID=0 but freshening assigns unique IDs).
; Spec: §01.4.3 (bare sigil), §03.3 (fresh ID assignment).
!(get-metatype $)
!(let ($a $b) ($ $) (=alpha $a $b))
