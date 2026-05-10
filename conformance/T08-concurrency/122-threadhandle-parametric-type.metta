; §21.14 Q3, §21.13.1 — ThreadHandle is parametric in result type.
; spawn! of a Number-producing atom yields (ThreadHandle Number);
; await! unwraps it.
!(import! &self concurrency)
!(let (($h (spawn! 42))) (get-type $h))
!(let (($h (spawn! 42))) (await! $h))
