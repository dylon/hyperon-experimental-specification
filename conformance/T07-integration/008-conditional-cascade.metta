(= (grade $score) 
  (if (>= $score 90) "A"
    (if (>= $score 80) "B"
      (if (>= $score 70) "C"
        "F"))))
!(grade 85)
!(grade 95)
!(grade 50)
