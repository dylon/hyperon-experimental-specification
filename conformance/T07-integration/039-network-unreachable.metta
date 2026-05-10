; §C.7j — NetworkUnreachable from das-barrier! when the underlying
; transport cannot reach a peer. Feature-gated on `das`.
!(import! &self das)
!(case (das-barrier!)
  (((Error $sym NetworkUnreachable) caught-network)
   ((Error $a $b) other-error)
   ($_ no-error)))
