; §17.2 — file-open! "wct" creates the file if not present.
!(import! &self fileio)
!(let* (($w (file-open! "/tmp/metta-spec-076.txt" "wct"))
        ($_ (file-write! $w "x")))
  done)
