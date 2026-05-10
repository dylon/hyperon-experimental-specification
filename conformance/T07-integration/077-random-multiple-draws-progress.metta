; §17.1 — successive draws progress the RNG state.
!(import! &self random)
!(set-random-seed &rng 0)
!(random-int &rng 0 1000)
!(random-int &rng 0 1000)
