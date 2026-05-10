; §11 — let* sequences multiple side effects, returns final binding
!(let* (($_1 (println! "a"))
        ($_2 (println! "b"))
        ($x  42))
  $x)
