# 06 — Conformance Profiles

A conforming MeTTa implementation must declare a **profile**:
the breadth of functionality it claims to support. Three
profiles form a strict containment lattice (Kernel ⊂ Core ⊂
Full). Orthogonal to that lattice is the **concurrency
sub-profile** (ST / MT-Shared / MT-Snapshot / MT-Partitioned)
covered in [`07-concurrency-sub-profiles.md`](07-concurrency-sub-profiles.md),
and the **feature gate** mechanism covered in this file.

This file explains all three dimensions and how to declare a
profile claim.

---

## 6.1 The Kernel ⊂ Core ⊂ Full lattice

Defined normatively in `spec/00-preamble.md §0.3`:

```
                                    ┌──────────────┐
                                    │     Full     │
                                    │              │
                                    │ Kernel       │
                                    │   + stdlib   │
                                    │   + builtin  │
                                    │     modules  │
                                    │   + FFI      │
                                    │   + bisim    │
                                    └──────┬───────┘
                                           │ ⊃
                                    ┌──────┴───────┐
                                    │     Core     │
                                    │              │
                                    │ Kernel       │
                                    │   + stdlib   │
                                    └──────┬───────┘
                                           │ ⊃
                                    ┌──────┴───────┐
                                    │   Kernel     │
                                    │              │
                                    │ Lex/parser   │
                                    │ Atoms        │
                                    │ Matching     │
                                    │ Spaces       │
                                    │ Kernel SOS   │
                                    │ Top-level    │
                                    │ Type system  │
                                    │ Modules      │
                                    │ Runner       │
                                    └──────────────┘
```

The arrows ⊃ are containment: Core is a strict superset of
Kernel; Full is a strict superset of Core.

### 6.1.1 Kernel profile

**Required spec sections.** §01–§10, Appendix A, B, C.

**Required conformance test suites.** T01–T04 (lexical,
parsing, matching, kernel) — totalling 38 + 42 + 74 + 85 =
239 tests.

**What it includes.**

- Lexical and parsing (§01–§02).
- Atom model and α-equivalence (§03).
- Matching, bindings, BindingsSet (§04).
- Atomspace abstract signature (§05).
- Kernel SOS — the 13 kernel instructions (§06).
- Top-level interpreter `metta()` (§07).
- Bidirectional type system (§08).
- Modules and pragmas (§09).
- Runner / event loop (§10).
- Error taxonomy for the operations above (Appendix C
  selectively).

**What it does NOT include.**

- Standard library operations (`+`, `if`, `let`, `cons-atom`,
  `match`, `assert-equal`, `format-args`, …). These are Core.
- Builtin modules (`random`, `fileio`, `json`, `das`,
  `catalog`). These are Full.
- Foreign-atom FFI (§18). This is Full.
- Bisimilarity reporting and the conformance harness in
  full (§19, §20). These are Full.

**Practical use.** Kernel is the minimum *language* — a
runtime that can parse MeTTa, evaluate kernel expressions, and
support modules. Most production-grade MeTTa implementations
target Core or Full; Kernel is mostly useful as a development
milestone (you implement Kernel first, then graduate).

### 6.1.2 Core profile

**Required spec sections.** Kernel's + §11–§16.

**Required conformance test suites.** Kernel's + T05
(typing), T06 (stdlib) — totalling 239 + 56 + 120 = 415
tests.

**What it adds over Kernel.**

- Standard library: control flow (§11), atom manipulation
  (§12), arithmetic (§13), space operations (§14), debug
  (§15), strings (§16).
- The bundled `stdlib.metta` (Appendix H). Loading this file
  is normatively part of Core.

**Practical use.** Core is the minimum *useful* language for
writing programs. Most MeTTa code at the user level depends on
the Core stdlib (`if`, `let`, `+`, `==`, `match`,
`println!`, `assert-equal`, …).

### 6.1.3 Full profile

**Required spec sections.** Core's + §17 + §18 + §19 + §20.

**Required conformance test suites.** Core's + T07
(integration) + applicable feature-gated tests — totalling
415 + 30 + (DAS / fileio / json subsets) ≈ 445+ tests.

**What it adds over Core.**

- Builtin modules (§17), gated by feature (see §6.2 below).
- Foreign-atom FFI contract (§18).
- Bisimilarity reporting (§19).
- Conformance test harness contract (§20).

**Practical use.** Full is the *production-grade* claim.
Vendors deploying MeTTa runtimes for application use should
target Full; the FFI contract makes them embeddable, and the
bisimilarity reporting makes them auditable.

---

## 6.2 Feature gates

Some Full-profile operations are gated on **optional features**
that an implementation MAY or MAY NOT provide. Feature gates
are **orthogonal** to both the profile (Kernel/Core/Full) and
the concurrency sub-profile (ST/MT-*). They are declared
normatively in `spec/00-preamble.md §0.3`.

The four currently-defined feature gates:

| Feature | Spec section | Provides                                                                                | Hard requirement                                            |
|---------|--------------|-----------------------------------------------------------------------------------------|-------------------------------------------------------------|
| `das`   | §17.4        | Distributed Atomspace module: `new-das!`, `das-barrier!`, related ops.                  | Sub-profile MT-Shared or stronger (for non-trivial barrier).|
| `fileio`| §17.2        | File I/O module: `file-read`, `file-write`, `file-exists`, `file-seek`, related ops.    | Host with filesystem access.                                |
| `random`| §17.1        | RNG module: `random!`, `random-int!`, `random-float!`, `random-seed!`.                  | Generally always available.                                 |
| `json`  | §17.3        | JSON module: `json-encode`, `json-decode`.                                              | Generally always available.                                 |

**Declaration mechanism.** Implementations declare features in
the conformance manifest's `features:` block (§20.4
extension). Tests targeting a gated feature are *skipped* (not
*failed*) on implementations that omit the feature.

Thus an implementation can be:

- Core, ST — minimal practical implementation.
- Full, ST, `random + json` — production runtime without
  filesystem or distribution.
- Full, MT-Shared, `das + fileio + random + json` — the HE
  baseline at 0.2.10 (modulo HE's actual feature set).
- Full, MT-Partitioned, `das + fileio + random + json` —
  thread-per-space distributed runtime.

The product space is large but not infinite; almost every
deployment lands in one of three or four canonical
configurations.

---

## 6.3 The profile manifest (`profile.yaml`)

A vendor declares a profile claim in a YAML manifest. The
schema is normative under `spec/20-conformance.md §20.4`. A
fully-populated example:

```yaml
# profile.yaml — declaration for an implementation's
# conformance run. Conventionally placed at the runtime's
# repository root, or alongside the runtime binary.

implementation_name: "ExampleRuntime"
implementation_version: "0.1.0"

profile: "Full"
                # one of: Kernel | Core | Full

sub_profile: "MT-Shared"
                # one of: ST | MT-Shared | MT-Snapshot |
                #         MT-Partitioned
                # default: ST

features:
  - "random"
  - "json"
  - "fileio"
                # subset of: das | fileio | random | json
                # tests targeting absent features are skipped

he_baseline_commit: "3f76dc46"
                # the HE commit this runtime is bisimilar with

# -------------------------------------------------------------
# Expected failures: tests known to fail on this implementation
# but expected to fail by mutual agreement (e.g., HE bug that
# this runtime has chosen not to replicate).
# -------------------------------------------------------------
expected_failures:
  - test: "T07-integration/021-pragma-scoping.metta"
    reason: "HE bug §E.9.U; this runtime implements spec §9.8.2"
  - test: "T07-integration/038-circular-import.metta"
    reason: "HE bug §E.9.G; this runtime detects per spec §9.6"

# -------------------------------------------------------------
# Exemptions: tests *not* run by this implementation due to
# host environment limitations (separate from features).
# -------------------------------------------------------------
exemptions:
  - test: "T08-concurrency/004-mt-shared-fork.metta"
    reason: "embedded runtime; host cannot fork"
```

**Field semantics.**

- `profile`, `sub_profile`, `features` — defined above.
  These determine which tests are *attempted* (the harness
  filters before running).
- `he_baseline_commit` — informational; the HE release this
  runtime claims to be observationally equivalent with.
- `expected_failures` — tests known to *fail*, with a reason.
  These count as `pass` in the conformance report (the harness
  has anticipated the failure). If such a test *passes*, the
  harness reports an *unexpected pass* — a signal that either
  the implementation has been fixed or the manifest is stale.
- `exemptions` — tests not attempted at all, with a reason.
  These count as `skip` and do not affect the pass / fail
  totals.

The standalone vendor baseline report at
[`../conformance/09-vendor-baseline-reports.md`](../conformance/09-vendor-baseline-reports.md)
walks through how to *populate* this manifest after running
the harness.

---

## 6.4 `expected_failures` vs `exemptions`

The two mechanisms are easy to confuse but they mean
different things:

| Mechanism             | Test is attempted? | Outcome reported as |
|-----------------------|--------------------|---------------------|
| `expected_failures`   | Yes                | `expected_failure`  |
| `exemptions`          | No                 | `skip`              |
| feature gate omission | No                 | `skip`              |

Use **`expected_failures`** when:

- The test exercises behaviour your implementation does not
  yet match.
- The mismatch is *known* to maintainers (so it is not a
  surprise).
- You expect to fix it, or to argue it is a spec / HE
  discrepancy.

Use **`exemptions`** when:

- The test cannot be *run* on your host environment (e.g.,
  no filesystem; no DAS network).
- Running the test would not produce a meaningful result.

Use **feature gate omission** when:

- The whole *category* of tests is irrelevant because you do
  not provide the feature.
- Listing each test individually as an exemption would be
  noisy.

A well-curated manifest minimises `expected_failures` over
time: each one is a known divergence and a hidden cost. A
well-curated manifest permanently lists `exemptions` only
for genuinely host-specific cases.

---

## 6.5 Declaring a profile: the responsibility involved

A profile claim is a public statement that:

1. **All required tests for the profile pass** (modulo
   declared `expected_failures` and `exemptions`).
2. **The implementation behaves observationally equivalently to
   HE** at the pinned commit (the bisimilarity criterion of
   §19), within the declared profile and feature set.
3. **The manifest is current.** A claim against an old HE
   baseline is not a claim against the current spec.

Mis-claiming is a common failure mode in early implementations:
declaring Full when the implementation is missing FFI; declaring
MT-Shared when the runtime has no thread-safe space; declaring
features it does not provide. The harness will catch most of
these immediately (tests fail), but some (silent FFI
divergence) require formal proof to detect.

**Recommended progression.** Start with Kernel + ST + no
features. Run the harness; iterate until clean. Add Core (load
`stdlib.metta`); iterate. Then Full. Then sub-profile MT, if
the runtime is multi-threaded. Then features, one at a time.

Each step should produce a *signed* manifest committed
alongside the runtime, ideally tagged with a commit hash so
auditors can reproduce.

---

## 6.6 Sub-profile and feature combinations matrix

A reference table of the most common configurations:

| Configuration                 | Profile | Sub-profile      | Features                       | Typical use                |
|-------------------------------|---------|------------------|--------------------------------|----------------------------|
| Minimal                       | Kernel  | ST               | none                           | Development milestone      |
| Embedded                      | Core    | ST               | none                           | Small-footprint host       |
| Standard                      | Full    | ST               | `random json`                  | Typical scripting          |
| Filesystem-aware              | Full    | ST               | `random json fileio`           | CLI tools                  |
| HE-equivalent (0.2.10)        | Full    | ST               | `random json fileio`           | Reference baseline         |
| Multi-threaded                | Full    | MT-Shared        | `random json fileio`           | Concurrent server          |
| Distributed                   | Full    | MT-Shared        | `random json fileio das`       | Hyperon-scale deployment   |
| Snapshot consistency          | Full    | MT-Snapshot      | `random json fileio`           | Consistent-query workload  |
| Per-space ownership           | Full    | MT-Partitioned   | `random json fileio`           | Actor-style architecture   |

The HE 0.2.10 baseline is **Full / ST / `random json fileio`**.
DAS is gated; MT sub-profiles are aspirational in HE 0.2.10.

---

## 6.7 What to read next

- **You declared MT or are planning to.** Go to
  [`07-concurrency-sub-profiles.md`](07-concurrency-sub-profiles.md).

- **You want to *run* the conformance harness.** Go to
  [`../conformance/05-running-the-harness.md`](../conformance/05-running-the-harness.md).

- **You want to populate a vendor baseline report.** Go to
  [`../conformance/09-vendor-baseline-reports.md`](../conformance/09-vendor-baseline-reports.md).

- **You want to extend the spec to add a new feature gate.**
  Go to [`11-versioning-and-extension.md`](11-versioning-and-extension.md).
