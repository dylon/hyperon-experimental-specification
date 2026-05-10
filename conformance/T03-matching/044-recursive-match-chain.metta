(parent alice bob)
(parent bob charlie)
!(match &self (parent alice $x) (match &self (parent $x $y) ($x $y)))
