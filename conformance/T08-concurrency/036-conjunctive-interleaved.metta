; Spec: §21.4 conjunctive query weakening
; A conjunctive query MAY observe interleaved mutations between sub-queries.
; This test is informational: any well-formed result is conformant; we
; assert only that the program does not produce an Error.
!(import! &self concurrency)
!(let* (($s (new-space))
        ($_  (add-atom $s (parent alice bob)))
        ($__ (add-atom $s (parent bob carol)))
        ($t  (spawn! (add-atom $s (parent alice dave))))
        ($r  (collapse (match $s (, (parent $x $y) (parent $y $z)) ($x $z))))
        ($___ (await! $t)))
  (size-atom $r))
