; Test: fileio write-then-read round-trip on /tmp/metta-spec-021.txt.
; Spec: §17.2
; Tagged platform-dependent: relies on /tmp being writable.
; Open separately for write and read because file-open's mode flags
; do not enable bidirectional access on a single handle (see §17.2).
!(import! &self fileio)
!(let* (($w (file-open! "/tmp/metta-spec-021.txt" "wct"))
        ($_ (file-write! $w "hello"))
        ($r (file-open! "/tmp/metta-spec-021.txt" "r")))
  (file-read-to-string! $r))
