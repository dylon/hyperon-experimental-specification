; §14 — query against an empty space returns no results
!(let (($s (new-space)))
  (match $s ($x) found))
