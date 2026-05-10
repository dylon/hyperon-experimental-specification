; §17.2 — write then re-open and read back a string. Tagged
; platform-dependent (relies on /tmp).
!(import! &self fileio)
!(let* (($w (file-open! "/tmp/metta-spec-044.txt" "wct"))
        ($_ (file-write! $w "round-trip"))
        ($r (file-open! "/tmp/metta-spec-044.txt" "r")))
  (file-read-to-string! $r))
