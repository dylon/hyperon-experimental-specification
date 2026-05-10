; §5.8.2, §21.14 Q4 — observers fire on the mutating thread,
; synchronously within the mutation's linearization point. Observable
; via the fact that a space's state after add-atom returns is
; consistent with the add having taken effect.
!(import! &self concurrency)
!(let* (($s (new-space))
        ($t (spawn! (let* (($_ (add-atom $s (m Z))))
                          (match $s (m $x) $x))))
        ($r (await! $t)))
  $r)
