# §20 — Conformance

## 20.1 Conformance suites [N]

Conformance tests live in `conformance/` under this spec's root,
organised into seven categories:

| Category        | Directory                      | Required for profile     |
|-----------------|--------------------------------|--------------------------|
| T01-lexical     | `conformance/T01-lexical/`     | Kernel                   |
| T02-parsing     | `conformance/T02-parsing/`     | Kernel                   |
| T03-matching    | `conformance/T03-matching/`    | Kernel                   |
| T04-kernel      | `conformance/T04-kernel/`      | Kernel                   |
| T05-typing      | `conformance/T05-typing/`      | Core                     |
| T06-stdlib      | `conformance/T06-stdlib/`      | Core                     |
| T07-integration | `conformance/T07-integration/` | Full                     |
| T08-concurrency | `conformance/T08-concurrency/` | Full + sub-profile MT    |

## 20.2 Test structure [N]

Each test is a pair of files:

- `NNN-name.metta` — the MeTTa source to run.
- `NNN-name.expected.yaml` — the expected observation, in YAML.

The expected-output YAML schema:

```yaml
results:            # list of per-directive result multi-sets
  - atoms:          # list of atoms for directive 1
      - "<atom>"    # atoms are in canonical text form
    order_significant: false    # default false
    bindings_modulo_alpha: true # default true
  - atoms: […]      # directive 2
stdout: "…"         # verbatim stdout content
stderr: "…"         # verbatim stderr content
errors: [...]       # list of error atoms (e.g. ["(Error x BadType)"])
terminates: true    # expected termination status; false means test should detect non-termination
tags:               # optional
  - "platform-dependent"
  - "uses-rng"
  - "informative"   # spec-3.0: test is non-normative (placeholder/documentation)
profile: "Kernel"   # minimum profile for this test
sub_profile: "ST"   # spec-2.1: required concurrency sub-profile (ST | MT-Shared | MT-Snapshot | MT-Partitioned); omit for sub-profile-agnostic tests
features:           # spec-3.0: list of required feature gates (§0.3)
  - "das"           # valid: das, fileio, random, json
das_replica_state: "converged"  # spec-3.0: DAS-test metadata (converged | mid-flight); see §17.4
```

If a field is omitted, its default is:

- `results`: empty.
- `stdout`, `stderr`: empty strings.
- `errors`: empty list.
- `terminates`: `true`.
- `profile`: the directory's default (T04 → Kernel, etc.).
- `order_significant`: `false`.
- `bindings_modulo_alpha`: `true`.
- `sub_profile`: omitted (test runs under any sub-profile).
- `features`: empty list (no feature gates required).
- `das_replica_state`: omitted (no DAS-specific behaviour).
- `tags`: empty list.

### 20.2.0 Spec-3.0 metadata fields [N, spec-3.0]

The `features:`, `sub_profile:`, and `das_replica_state:` fields were
introduced in spec-3.0. Their semantics:

- **`features:`** — A list of feature-gate names (§0.3) the target
  implementation MUST provide for this test to run. The reference
  conformance harness (`verification/run-conformance.py`) accepts a
  `--features` CLI flag listing the target's available features;
  tests requiring features absent from this set are reported with
  status `skip`. Implementations MAY use any equivalent feature-
  detection mechanism. If `--features` is omitted, the legacy
  behaviour applies (no feature filtering; tests are run unconditionally
  and may fail if a required feature is absent).

- **`sub_profile:`** — Restricts the test to a specific concurrency
  sub-profile per §21.2. Tests with `sub_profile: ST` MUST be run on
  ST implementations; tests with `sub_profile: MT-Shared` MUST be run
  on MT-Shared (or stronger) implementations. The harness skips
  sub-profile-mismatched tests automatically.

- **`das_replica_state:`** — A `DistributedSpace`-specific metadata
  flag with values `converged` or `mid-flight` (§17.4). The semantics:
  - `converged` — the test inserts a `das-barrier!` (§21.13.5) before
    observation; cross-replica result equality is required.
  - `mid-flight` — the test deliberately observes pre-barrier state;
    cross-replica result divergence is permitted.
  
  The reference harness skips `mid-flight` tests on targets without
  the `das` feature gate.

These spec-3.0 fields are **additive**: tests written before spec-3.0
remain valid (the new fields are optional and default to absent).

### 20.2.1 Test-authoring requirements [N]

Conformance tests MUST be written against the public-facing
vocabulary of the spec only.

- Tests MUST NOT directly invoke or inspect underscore-prefixed
  stdlib helpers (§11.0.1) — such symbols are implementation-
  internal and may be renamed, removed, or absent in conforming
  implementations. Tests that do so are non-portable. Helpers may
  be exercised indirectly through their public wrappers (e.g.,
  `foldl-atom` instead of `_minimal-foldl-atom`).
- Tests SHOULD match on error *code atoms* (§C) rather than on
  error *message text*, since message text is
  implementation-defined per §C.8.
- Tests SHOULD NOT rely on implementation-specific module IDs,
  variable IDs, or other internal numerical identifiers (§09.2.2).

## 20.3 Test harness contract [N]

Each implementation provides an executable `run-metta`:

```
run-metta [options] INPUT.metta > OUTPUT.yaml
```

The implementation MUST produce an OUTPUT.yaml with fields matching
those specified above. The harness comparator (a separate tool, spec
provides a reference implementation) then:

1. Parse OUTPUT.yaml.
2. Parse the `.expected.yaml` file.
3. Compare field by field, with observational-equivalence rules:
   - `atoms` compared as multi-sets (per directive), modulo α.
   - `stdout`, `stderr` compared as ordered strings.
   - `errors` compared as multi-sets, modulo α.
   - `terminates` compared for equality.

## 20.4 Profile declaration [N]

An implementation declares its profile by providing a `profile.yaml`:

```yaml
profile: Kernel        # or Core, or Full
sub_profile: ST        # ST | MT-Shared | MT-Snapshot | MT-Partitioned (default ST)
exemptions:            # tests entirely skipped (must match an exemption category)
  - "T06-stdlib/random-*"
  - "T07-integration/fileio-*"
expected_failures:     # known-failing tests; still run but not counted as failures
  - "T02-parsing/xx-file-write-error-atom.metta"
  - "T07-integration/xx-circular-import-raises-error.metta"
modules:               # for Full profile only
  - name: "stdlib"
    version: "1.0"
  - name: "random"
    version: "1.0"
```

The `sub_profile` field declares the implementation's concurrency
sub-profile per §21.2. ST is the default. Implementations declaring
ST automatically skip every test in `T08-concurrency/`; the harness
treats those tests as exempt-by-sub-profile (clean diagnostic, not
failure). `MT-Snapshot`-declaring implementations run all
MT-Shared tests PLUS the snapshot-specific subset (§21.4 rule
MT-SNAPSHOT).

The `(pragma! sub-profile)` read-only form (§9.8.1, §21.14 Q1)
exposes the `sub_profile` value to running MeTTa programs. A
setter form `(pragma! sub-profile <value>)` with `<value>`
matching the manifest is a no-op; otherwise it raises
`SubProfileManifestConflict` (§C.7h).

Exemptions are acceptable only for:

- Platform-dependent tests (`tags: platform-dependent`).
- RNG tests requiring specific algorithms.
- Builtin modules not provided by the implementation (if profile is
  Full and the module is marked informative, §17).
- Concurrency tests when `sub_profile: ST` (automatic).

**Expected failures.** Distinct from exemptions,
`expected_failures:` lists tests that are KNOWN to fail on a
specific implementation (typically a tracked HE-vs-spec
discrepancy — see §E.9.2). Expected-failure tests ARE executed;
their failures are reported as diagnostics (not counted against
the pass/fail totals). If an `expected_failures` test *passes*
unexpectedly, it is flagged as an "unexpected pass" for
implementation review. This mechanism allows the spec's
conformance suite to remain authoritative while acknowledging
implementation bugs tracked in §E.9.2.

## 20.5 Reporting format [N]

The harness produces a report:

```yaml
implementation: "..."
version: "..."
profile_claimed: "Kernel"
total_tests: 674
passed: 468
failed: 2
failures:
  - test: "T04-kernel/042-chain-scope.metta"
    reason: "results mismatch: got [...], expected [...]"
  - test: "T06-stdlib/format-args-unicode.metta"
    reason: "stdout mismatch"
```

## 20.6 Platform-dependent exemptions [N]

Tests tagged `platform-dependent` may:

- Use filesystem operations (§17.2).
- Assume a specific line-ending convention.
- Assume a specific numeric-locale setting.

Implementations on non-target platforms MUST NOT fail these tests;
they MUST be skipped with a clear diagnostic.

## 20.7 RNG and floating-point exemptions [N]

RNG tests should test statistical properties, not specific values,
unless the test explicitly pins an algorithm (e.g.,
"using rand::StdRng seeded with 42").

Transcendental-function tests (sin, cos, log, sqrt, etc.) may
specify a tolerance in ULPs:

```yaml
precision_ulp: 1
```

Implementations with different numeric libraries MAY fail such a test
only if their output differs beyond the tolerance.

## 20.8 Multiple-implementation bisimilarity testing [N]

For testing bisimilarity *between* two implementations (not just
between an implementation and the reference):

1. Run both under the same test suite.
2. Compare their YAML outputs using the same comparator.
3. For tests with `order_significant: true`, compare ordered.
4. A pair `(I₁, I₂)` passes mutual-bisimilarity iff every test
   produces α-equivalent observations under `≈_obs`.

## 20.9 Test categories and expected counts [N]

Current corpus (spec-3.0.5 baseline):

- T01-lexical: 48 tests
- T02-parsing: 55 tests
- T03-matching: 74 tests
- T04-kernel: 102 tests
- T05-typing: 76 tests
- T06-stdlib: 213 tests
- T07-integration: 73 tests
- T08-concurrency: 33 tests (sub-profile MT only)

Total: 674 tests. The suite is expected to grow to ~1000+ tests
over time.

## 20.10 Fail-open vs. fail-closed [N]

By default, a feature that the spec does not cover is **undefined
behavior**; implementations may differ without failing conformance.
Only features explicitly in the reserved-symbols catalog (§B) and
specified in §06–§18 are mandatory.

Implementations MAY add their own features (new stdlib ops, new
modules) provided they:

- Do not redefine reserved symbols.
- Do not break observable equivalence on conforming programs.

## 20.11 Spec versioning and test-suite versioning [N]

A conformance claim is against a specific spec version:

```
run-metta --conformance-version=1.0.0 test.metta
```

When the spec is bumped (§00.4), the test suite is simultaneously
re-versioned. Implementations SHOULD state which spec version their
conformance claim is against.

## 20.12 Reference implementation [N]

MeTTa HE at commit `3f76dc46` IS the reference implementation against
which this spec was written. HE passes (or is expected to pass)
every conformance test by construction. Bugs in HE relative to this
spec are documented in Appendix E §E.9; such bugs result in (a) an
HE patch, or (b) a spec patch, as judged appropriate.

## 20.13 Conformance tests [N]

This section itself has no dedicated tests; it defines the *format*
of the tests for §01–§18.
