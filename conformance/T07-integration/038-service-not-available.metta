; §C.7g — ServiceNotAvailable is raised by DAS operations when the
; remote DAS service cannot be reached. Gated on the `das` feature
; gate; without a running DAS service this test skips.
!(import! &self das)
!(case (das-find-name! "test")
  (((Error $sym ServiceNotAvailable) caught-svc-unavailable)
   ((Error $a $b) other-error)
   ($_ no-error)))
