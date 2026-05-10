; §11 — conditional whose branch has a side effect
!(if True (let* (($_ (println! "taken"))) yes) no)
