; §17.2 — opening a non-existent file in read-only mode must
; raise an Error atom, not return a usable handle.
!(import! &self fileio)
!(case (file-open! "/no/such/path" "r")
  (((Error $a $c) caught-no-such-file)
   ($_ other)))
