; §11.5 — negative test for let star bad shape: should raise an Error atom.
; Uses `case` to match the error code symbolically and avoid runtime
; address dependencies.
!(case (let* 1 done)
  (((Error $a $c) caught)
   ($_ other)))
