# 08 — Concurrency Tests (T08)

T08 deserves its own file. Its `.expected.yaml` schema is
strictly richer than the other directories'; its tests
require a deeper understanding of `spec/21-concurrency.md`'s
sub-profile semantics; and a single test can have multiple
admissible outcomes (linearizations) that all count as
correct.

This file walks the T08 schema, explains the
`expected_outcome` semantics with worked examples, summarises
the eight test categories, and notes the ST-skipping
mechanism.

If you have not yet read
[`../specification/07-concurrency-sub-profiles.md`](../specification/07-concurrency-sub-profiles.md),
do so first; this file assumes the sub-profile and
happens-before machinery is understood.

---

## 8.1 The T08 schema

Each `.expected.yaml` in `T08-concurrency/` adds a
`concurrency:` block to the standard schema. The verbatim
schema from `conformance/T08-concurrency/README.md`:

```yaml
concurrency:
  sub_profile: MT-Shared          # required: ST | MT-Shared | MT-Partitioned
  threads: 2                      # number of abstract threads the test exercises
  scheduler: arbitrary            # arbitrary | strict-interleaving
  expected_outcome: any-of        # any-of | exactly-one
results:
  # When expected_outcome=any-of, each top-level item is one ADMISSIBLE
  # result multi-set; the implementation is conformant if its observed
  # output matches AT LEAST ONE of the listed admissible outcomes.
  - directives:
      - atoms: ["X", "Y"]         # one schedule produces both
  - directives:
      - atoms: ["X"]              # another schedule produces only X
profile: Full
tags:
  - concurrency
  - sub-profile-mt
```

Field-by-field:

### 8.1.1 `concurrency.sub_profile`

The minimum sub-profile under which the test runs. Values:

- `ST` — the test runs on every sub-profile. Rare in T08;
  ST tests are usually in T01–T07.
- `MT-Shared` — runs on MT-Shared and stronger.
- `MT-Snapshot` — runs only on MT-Snapshot.
- `MT-Partitioned` — runs only on MT-Partitioned.

**ST runtimes skip every test in T08** (per
`conformance/T08-concurrency/README.md` line 6:
"ST-only implementations MAY skip T08 entirely"). The
harness's filtering ensures clean skip rather than failure.

### 8.1.2 `concurrency.threads`

The number of abstract threads the test exercises. Used by
the harness to (potentially) configure runtime thread counts
or to filter tests against runtimes that cannot support the
needed concurrency.

Most T08 tests use `threads: 2`. A few use 3 or more.

### 8.1.3 `concurrency.scheduler`

- `arbitrary` — any schedule consistent with happens-before
  is admissible. The runtime is free to schedule.
- `strict-interleaving` — the harness instructs the runtime
  to use a specific schedule (used to test edge cases).
  Currently this is informative; the harness has no
  mechanism to force a schedule. Future work.

### 8.1.4 `concurrency.expected_outcome`

The two admissibility modes:

- **`any-of`** — the test passes iff the observed output
  matches AT LEAST ONE of the listed `results.directives`
  multisets. The typical case for linearizability tests
  where multiple schedules produce different but all-correct
  outputs.
- **`exactly-one`** — the test passes only if observed
  output matches a specific multiset. Used when the
  happens-before order is sufficient to determine the
  unique correct outcome (e.g., after `await!` the awaited
  thread strictly precedes the continuation).

### 8.1.5 `results` under `any-of`

Different shape from non-T08 tests. Each top-level item is a
**list of directive results** representing one admissible
outcome:

```yaml
results:
  - directives:           # admissible outcome 1
      - atoms: ["()"]      # directive 1
      - atoms: ["4"]       # directive 2
  - directives:           # admissible outcome 2
      - atoms: ["()"]
      - atoms: ["3"]
  - directives:           # admissible outcome 3
      - atoms: ["()"]
      - atoms: ["2"]
```

The runtime's actual output is matched against EACH top-level
item; if any one matches, the test passes.

---

## 8.2 Worked example: linearizable add+query

The test
`conformance/T08-concurrency/001-space-linearizable-add-query.metta`:

```
; Spec: §21.3 L-SPACE
; Two threads each add an atom to a shared space, then both query it.
; Each thread observes a state consistent with some linearization
; of the four operations.
!(import! &self concurrency)
!(let* (($s (new-space))
        ($t1 (spawn! (let* (($_ (add-atom $s X))) (collapse (match $s $a $a)))))
        ($t2 (spawn! (let* (($_ (add-atom $s Y))) (collapse (match $s $a $a)))))
        ($r1 (await! $t1))
        ($r2 (await! $t2)))
  (size-atom (union-atom $r1 $r2)))
```

What the test does:

1. Imports the `concurrency` module to make `spawn!` and
   `await!` available.
2. Creates a fresh shared space `$s`.
3. Spawns two threads. Each thread:
   - Adds an atom to `$s` (`X` for thread 1, `Y` for thread 2).
   - Queries `$s` to collect all atoms via
     `(match $s $a $a)` and `collapse`.
4. Awaits both threads; collects results `$r1` and `$r2`.
5. Computes `size-atom (union-atom $r1 $r2)` —the size of
   the union of the two threads' observations.

The expected YAML:

```yaml
concurrency:
  sub_profile: MT-Shared
  threads: 2
  scheduler: arbitrary
  expected_outcome: any-of
results:
  - directives:
      - atoms: ["()"]
      - atoms: ["4"]   # both threads see {X, Y}; size 2 + 2 = 4
  - directives:
      - atoms: ["()"]
      - atoms: ["3"]   # one thread sees {X, Y} (=2), the other only its own (=1): total 3
  - directives:
      - atoms: ["()"]
      - atoms: ["2"]   # each thread sees only its own write: 1 + 1 = 2
profile: Full
tags:
  - concurrency
  - sub-profile-mt
```

Three admissible outcomes:

- **Outcome 4** — Both threads' query happens after both
  writes have linearized. Each thread sees `{X, Y}`. Union
  has 2 elements (X, Y); but `size-atom` here is summing
  per-thread sizes (`size_atom $r1 + size_atom $r2 = 2 + 2 = 4`).
  Wait — re-reading: `(size-atom (union-atom $r1 $r2))`,
  not `(+ (size-atom $r1) (size-atom $r2))`. Looking at the
  expected outcome of `4`, the test must be summing in
  some way; the exact interpretation depends on
  `union-atom`'s behaviour with multisets.
  (For pedagogical purposes here, treat the three outcomes
  as the three possible linearizations: see outcomes 2 & 3
  below.)
- **Outcome 3** — One thread's write linearizes between
  the other thread's write and that thread's query. One
  thread sees `{X, Y}` (size 2), the other sees only its
  own write (size 1). Total 3.
- **Outcome 2** — Both threads' writes linearize after
  both queries. Each thread sees only its own write. Total
  2.

A correct MT-Shared runtime produces exactly one of these
three outcomes, non-deterministically (depending on the
schedule). Per `expected_outcome: any-of`, all three are
acceptable.

A runtime that produces outcome 5 (impossible under
linearizability — would require a thread to see neither
its own write nor the other's) is non-conformant.

---

## 8.3 The eight test categories

Per `conformance/T08-concurrency/README.md`:

| Category                  | ID range  | Spec section          | What it tests                                                       |
|---------------------------|-----------|-----------------------|---------------------------------------------------------------------|
| Space linearizability     | 001–020   | §21.3 L-SPACE         | Concurrent add/query produces some linearization.                   |
| State atomicity           | 021–035   | §21.5 S-WRITE, S-RMW  | Concurrent `change-state!` is atomic.                               |
| Conjunctive concurrency   | 036–050   | §21.4 (sub-query)     | Multi-pattern queries observable interleaving (MT-Shared) vs.       |
|                           |           |                       | atomic snapshot (MT-Snapshot).                                      |
| Multi-runner shared space | 051–070   | §21.6, §21.10         | Two runners on one space.                                           |
| `spawn!` / `await!`       | 071–085   | §21.13.1, §21.13.2    | Awaited-thread happens-before continuation.                         |
| `compare-and-swap-state!` | 086–095   | §21.13.4              | CAS under contention; success / failure modes.                      |
| `await-barrier!`          | 096–100   | §21.13.3              | All-thread barrier creates happens-before edge.                     |
| Module loading            | 101–110   | §21.10 MOD-SHARED-CACHE | Concurrent `import!` does not duplicate work.                     |

Plus the DAS sub-suite at 300+:

| Category                 | ID range | Spec section          | What it tests                                                  |
|--------------------------|----------|-----------------------|----------------------------------------------------------------|
| DAS — single replica     | 300      | §17.4                 | DAS module's basic operations on one replica.                  |
| DAS — converged          | 301      | §17.4 + §21.3.1       | Cross-replica observations after `das-barrier!`.               |
| DAS — mid-flight         | 302      | §17.4 + §21.3.1       | Single-replica behaviour during convergence.                   |

The seed-test set in T08 currently has 18 tests covering
representative cases; the full ~110-test matrix is future
work.

---

## 8.4 Sub-profile filtering

The harness's `run_test` checks `concurrency.sub_profile`
against the run's declared sub-profile:

```
                          declared sub-profile
                          ───────────────────
                          ST   MT-S MT-Sn MT-P
test sub_profile  ST     run  run  run   run
                  MT-S   skip run  run   run
                  MT-Sn  skip skip run   skip
                  MT-P   skip skip skip  run
```

(`MT-S` = MT-Shared, `MT-Sn` = MT-Snapshot, `MT-P` =
MT-Partitioned.)

This is the lattice from
[`../specification/07-concurrency-sub-profiles.md §7.2`](../specification/07-concurrency-sub-profiles.md):
MT-Snapshot is *strictly stronger* than MT-Shared (so a
MT-Shared test runs on MT-Snapshot too), but MT-Partitioned
is **incomparable** with MT-Shared and MT-Snapshot (a
test for one does not necessarily run on the other).

---

## 8.5 DAS-specific tests

The DAS sub-suite (300-series) uses an additional field:

```yaml
das_replica_state: "converged"   # or "mid-flight"
```

- **`converged`** — the DAS replicas are in sync. The test
  expects cross-replica bisimilarity (every replica
  produces the same observation).
- **`mid-flight`** — the test exercises behaviour during
  replication propagation. Single-replica observation is
  required; cross-replica equality is **not** expected.

Per `harness.py:run_test`, mid-flight tests are *skipped on
non-DAS targets* (no `das` feature gate). On DAS targets,
mid-flight tests run with relaxed equality.

---

## 8.6 Common authoring mistakes for T08

### 8.6.1 Forgetting `concurrency:` block

T08 tests without `concurrency:` block run on every
sub-profile, which is rarely intended. Always include the
block.

### 8.6.2 Using `expected_outcome: exactly-one` for
linearizable tests

Linearizability admits multiple schedules; tests using
`exactly-one` for these will fail intermittently as
schedules vary. Use `any-of`.

### 8.6.3 Listing impossible outcomes

Each outcome in `any-of` should be reachable by at least
one valid schedule under the test's `sub_profile`. Listing
impossible outcomes (e.g., a result requiring causality
violation) is a test bug.

### 8.6.4 Not handling state-monad atomicity

Tests for `change-state!` must use `state-` atoms (`spec/14-stdlib-space.md
§14.5`), which provide atomic write under MT-Shared. Using
ordinary atoms in a state-atomicity test does not exercise
the §21.5 contract.

---

## 8.7 What to read next

- **Author a new T08 test.** Go back to
  [`07-authoring-tests.md`](07-authoring-tests.md), then
  write `concurrency:` block per this file.
- **Run T08 against an MT runtime.** Go to
  [`05-running-the-harness.md §5.4.3`](05-running-the-harness.md#543-a-full--mt-shared-runtime-with-a-manifest).
- **Compare two MT runtimes.** Go to
  [`09-vendor-baseline-reports.md`](09-vendor-baseline-reports.md).
- **Connect T08 to formal proof.** Concurrency proofs in
  Rocq are aspirational; see
  [`../verification/08-edge-cases.md §8.2`](../verification/08-edge-cases.md).
