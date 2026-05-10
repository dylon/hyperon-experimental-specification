; §17.2 — reading from an empty file returns "".
!(import! &self fileio)
!(let* (($w (file-open! "/tmp/metta-spec-045.txt" "wct"))
        ($_ (file-write! $w ""))
        ($r (file-open! "/tmp/metta-spec-045.txt" "r")))
  (file-read-to-string! $r))
