; Test: a function argument declared with type `Atom` accepts any
; argument at interpreter-level match_types, regardless of its
; synthesized type. This exercises the Atom-wildcard rule
; (TMATCH-ATOM-LEFT / TMATCH-ATOM-RIGHT, §8.5.0b, §8.5.1).
;
; The function `f` declared `(-> Atom Number)` must accept a Number,
; a String, a Symbol, an Expression without producing BadArgType.

(: f (-> Atom Number))
(= (f $anything) 42)

!(f 1)
!(f "hello")
!(f foo)
!(f (a b c))
