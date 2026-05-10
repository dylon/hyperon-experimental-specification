# T08 — Concurrency Conformance Tests

This directory contains conformance tests for §21 (Concurrency
Model). Tests in this directory are required only for implementations
declaring sub-profile MT-Shared or MT-Partitioned in their conformance
manifest. ST-only implementations MAY skip T08 entirely.

## Per-test YAML schema extension

Concurrency tests use the standard `.expected.yaml` schema (see
`../README.md`) with one additional top-level field, `concurrency:`:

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

**`sub_profile`**: the minimum sub-profile needed to run the test.
ST implementations skip the test (clean diagnostic, not failure).

**`threads`**: how many concurrent threads the test program creates
(via `spawn!` or via the host harness running multiple runners).

**`scheduler`**: `arbitrary` allows any happens-before-respecting
schedule; `strict-interleaving` instructs the harness to enforce a
specific schedule (used to test edge cases).

**`expected_outcome`**:
- `any-of`: the test passes iff observed output matches AT LEAST one
  of the listed `results.directives` multi-sets. Used for tests where
  multiple linearizations are admissible (typical case).
- `exactly-one`: the test passes only if observed output matches a
  specific multi-set. Used for tests with strong guarantees (e.g.,
  `await!` strictly orders the awaited thread before continuation).

## Test categories

| Category                  | Test ID range | Subject                                                                    |
|---------------------------|---------------|----------------------------------------------------------------------------|
| Space linearizability     | 001–020       | §21.3 L-SPACE under concurrent add/query                                   |
| State atomicity           | 021–035       | §21.5 S-WRITE, S-RMW under concurrent change-state!                        |
| Conjunctive concurrency   | 036–050       | §21.4 sub-query interleaving observable                                    |
| Multi-runner shared space | 051–070       | §21.6 + §21.10 two runners on one space                                    |
| `spawn!` / `await!`       | 071–085       | §21.13.1 / §21.13.2 happens-before                                         |
| `compare-and-swap-state!` | 086–095       | §21.13.4 CAS success/failure under contention                              |
| `await-barrier!`          | 096–100       | §21.13.3 happens-before barrier                                            |
| Module loading            | 101–110       | §21.10 MOD-SHARED-CACHE under concurrent import!                           |

## Initial seed tests

This release seeds representative tests in each category (file naming
convention `NNN-name.metta`). The full ~110-test matrix is future
work; the seed tests demonstrate the schema and serve as a smoke test
for any MT implementation.

## Reference implementation

MeTTa HE 0.2.10 is sub-profile ST and does NOT pass any T08 test;
this is by-design (HE declares ST in its manifest, so T08 is
skipped). A future MT implementation built on `Arc<RwLock<>>` over
`DynSpace` would be the first reference for these tests.
