# 01 — What Conformance Tests Prove

This file fixes the *meaning* of the conformance test corpus
before any technical detail. Two things matter:

1. The conformance criterion `≈_obs` defined in
   `spec/19-bisimilarity.md`.
2. The relationship between empirical conformance testing
   (this subtree) and formal bisimulation proof (the
   `../verification/` subtree).

Once the framing is clear, the rest of the subtree is
operational mechanics.

---

## 1.1 The `≈_obs` criterion

Per `spec/19-bisimilarity.md §19.4`, two MeTTa runs `r₁` and
`r₂` are **observationally equivalent**, written
`r₁ ≈_obs r₂`, iff their **observation tuples** are equal.
The observation tuple is a 5-tuple:

```
observation(r) = ⟨ results(r),
                   errors(r),
                   stdout(r),
                   stderr(r),
                   terminates(r) ⟩
```

with the following equality semantics:

- **`results(r)`** — a list (one element per `!` directive)
  of multisets of result atoms. Each multiset is compared
  modulo α-equivalence (`spec/03-atoms.md §3.12`); element
  ordering within a multiset is **not** observable unless
  the test sets `order_significant: true`.
- **`errors(r)`** — a multiset of error atoms; always
  order-insensitive (per `spec/19-bisimilarity.md §19.1.2`).
- **`stdout(r)`, `stderr(r)`** — verbatim string content.
  Both are compared **bit-exact**, including newlines.
- **`terminates(r)`** — boolean: true iff the program
  reached final state without hanging.

Two runs whose observation tuples are equal under these
rules are observationally equivalent. Two runs whose
observation tuples differ on any component are not.

### 1.1.1 What is *not* observable

The observation tuple is intentionally narrow.
`spec/19-bisimilarity.md §19.2` lists what is not observable:

- **Variable IDs.** Two atoms differing only in fresh
  variable IDs are α-equivalent.
- **Internal step counts.** A run that takes 100 steps and a
  run that takes 1,000 steps are equivalent if their
  observations agree.
- **Wall-clock time.** Performance is not part of `≈_obs`.
- **Memory layout, atom interning choices.** Internal
  representation choices are invisible.
- **Side-effect ordering across unrelated atoms.** Within
  one directive, ordering between two side effects on the
  same stream is observable; across directives or across
  unrelated streams, only the multiset of effects is.

The narrowness is the point: it lets implementations diverge
internally while staying observationally identical. An
implementation in Python is bisimilar to one in Rust (and to
HE) iff their `≈_obs` agrees on every program — internal
choices can differ freely.

### 1.1.2 The α-equivalence rule for observations

Per `spec/19-bisimilarity.md §19.3`:

> Variable IDs in result atoms are not observable. Two atoms
> are α-equivalent (written `≡α`) iff they are equal after
> renaming variable IDs to a canonical sequence in
> left-to-right traversal order.

The harness's `verification/conformance_harness/alpha.py`
implements this canonicalisation: it walks the atom in
traversal order and rewrites each variable to `("_", k)`
where `k` is the position of its first occurrence. Two atoms
are α-equivalent iff their canonical forms are
**Leibniz-equal** (deep structural equality).

A common pitfall: comparing variable *names* between
implementations. The names `$x`, `$y`, `$_42` are all
α-equivalent if the variable occupies the same positional
slot. Implementations are free to choose names internally.

---

## 1.2 The conformance suite as empirical sampling

Bisimilarity (`spec/19-bisimilarity.md §19.5`) requires that
`≈_obs` hold for **every** MeTTa program. There are, of
course, infinitely many programs.

The conformance corpus picks **674** programs (T01–T08) and
checks `≈_obs` on each. Passing all 674:

- is **strong evidence** that the implementation is
  bisimilar to HE on a *systematically chosen* sample;
- is **not a proof** that the implementation is bisimilar on
  *every* program;
- is *very likely* to fail catastrophically — if the
  implementation diverges from HE in some commonly-exercised
  way, several tests typically fail at once, making the bug
  visible.

Failing one test is, conversely, a **counter-example** to
bisimilarity: a single concrete program whose `≈_obs` does
not hold disqualifies the bisimilarity claim. The
implementation is non-bisimilar; further investigation is
required.

The 674-test count is informative; the suite grows over
spec versions. spec-3.0 added T08, T07, and several T06
tests; future MINOR releases will add more. The relationship
"more tests = stronger evidence" is monotone, but the suite
is curated rather than exhaustive.

### 1.2.1 Coverage philosophy

Test selection is documented in `conformance/README.md`:

- **One test per kernel rule.** Every named §06 rule has at
  least one T04 test exercising the conditions for the
  rule's premise to fire.
- **One test per matching rule.** §04's 16-pair table is
  covered by the 74 tests in T03.
- **Per-op tests in §11–§16.** Each stdlib operation has at
  least one positive (correct usage) test and one negative
  (error-emitting usage) test in T06.
- **Integration tests in T07.** Programs combining multiple
  operations across types, modules, and grounded ops.
- **Sub-profile-specific tests in T08.** Tests that only
  pass on the relevant concurrency sub-profile.

The 674 number is approximate; future spec PATCH / MINOR
releases may add tests without changing the criterion.

---

## 1.3 Reference baseline: HE at 3f76dc46

The harness compares the target's observations against
`.expected.yaml` files. Those files were authored by running
HE (specifically, `metta-repl` built from commit
`3f76dc46`, corresponding to the `MeTTa HE 0.2.10` release)
and recording its observations.

Implications:

- HE 0.2.10 passes every test by construction.
- A vendor implementation that produces the same
  observations as HE 0.2.10 passes every test.
- A vendor implementation that *correctly implements the
  spec* may still fail tests where the spec disagrees with
  HE (the §E.9 discrepancies). For these, the manifest
  declares `expected_failures` with reason "spec §X.Y vs.
  HE bug §E.9.W"; see
  [`../specification/10-conformance-checker-workflow.md §10.7`](../specification/10-conformance-checker-workflow.md#107-handling-he-divergences).

The `he_baseline_commit` field in the profile manifest
records which HE commit a vendor's claim is against. A
manifest pinned to a stale commit is a stale claim.

---

## 1.4 Empirical vs. formal

The conformance suite is **empirical**: finite, sampled,
checked by running. The Rocq mechanization in
`../../mechanization/` is **formal**: proves the
bisimilarity criterion for every program (under stated
axioms).

| Aspect                      | Conformance corpus            | Rocq mechanization                           |
|-----------------------------|-------------------------------|----------------------------------------------|
| Coverage                    | 674 programs                  | infinite (all programs)                      |
| Method                      | run + compare                 | inductive proof in Coq                       |
| Failure mode                | counterexample (test fails)   | counterexample (proof obligation undischarged)|
| Cost to vendor              | low (run a script)            | high (write a Coq proof)                     |
| Strength of evidence        | strong empirical              | mechanically-checkable theorem               |
| Trust radius                | the harness itself            | Coq's kernel (very small)                    |
| Updates with spec evolution | re-run                        | re-prove (often non-trivial)                 |

The two are **complementary**, not competing:

- A vendor with conformance passing but no formal proof has
  empirically demonstrated bisimilarity on a curated
  corpus.
- A vendor with a formal proof but failing tests has
  proven bisimilarity in a model that diverges from
  practice (typically a bug in the proof's encoding of the
  implementation).
- A mature vendor has both.

The bisim proof recipe is in
[`../verification/06-bisim-proof-recipe.md`](../verification/06-bisim-proof-recipe.md);
the conformance harness is the subject of this subtree.

---

## 1.5 What "conformance" guarantees

A passing conformance run guarantees:

- The target produces observation tuples on the 674
  selected programs that match HE's tuples.
- Modulo declared `expected_failures` and `exemptions`,
  no test failed.
- The target satisfies the §20.3 CLI contract (otherwise
  the harness cannot drive it).

A passing conformance run does **not** guarantee:

- Bisimilarity on programs not in the corpus.
- Performance equivalence with HE.
- Memory-bound equivalence with HE (a runtime that uses
  100× memory may pass).
- Concurrency safety beyond the sub-profile rules
  exercised by T08.
- Compile correctness (for runtimes that compile MeTTa to
  another language).

For the unguaranteed properties, additional work is needed:
benchmarks for performance, memory profiling, formal proof
for full bisimilarity, separate compile-correctness proofs.

---

## 1.6 Why this matters for vendors

If you are a vendor declaring conformance:

- Treat the test corpus as a *necessary*, not *sufficient*,
  condition for bisimilarity.
- Investigate every failure: classify as your-bug,
  HE-divergence, spec-bug, or test-bug
  ([`../specification/10-conformance-checker-workflow.md §10.4`](../specification/10-conformance-checker-workflow.md#104-the-workflow)).
- Pin your manifest's `he_baseline_commit`.
- Consider a formal bisim proof for high-stakes deployments
  (`../verification/`).
- Re-run the harness when the spec or your runtime changes.

The conformance run is not a one-time event; it is a
permanent property of the runtime that should be
re-validated whenever either side moves.

---

## 1.7 What to read next

- **Tour the test corpus.** Go to
  [`02-test-corpus-tour.md`](02-test-corpus-tour.md).
- **Read the test format.** Go to
  [`03-test-format.md`](03-test-format.md).
- **Run the harness.** Go to
  [`05-running-the-harness.md`](05-running-the-harness.md).
- **Understand the relationship to the formal proof.** Go
  to
  [`../verification/01-introduction.md`](../verification/01-introduction.md).
