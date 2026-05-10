# 10 — Conformance Checker Workflow

This file is for engineers who **have** an existing MeTTa
runtime — built by them or by someone else — and want to
declare and validate its conformance. It is the shortest of
the three workflow files because most of the operational
detail is in
[`../conformance/`](../conformance/), which this file points
to.

---

## 10.1 Prerequisites

Before starting:

- You have a working MeTTa runtime, callable from the shell
  as a binary that satisfies the §20.3 CLI contract:
  `<binary> <metta-file>` reads a `.metta` source, writes
  per-directive results to stdout (one block per `!` directive,
  separated by blank lines), writes traces to stderr, and
  exits 0 on success.
- You have read or skimmed
  [`06-conformance-profiles.md`](06-conformance-profiles.md)
  and know which profile + sub-profile + features your
  runtime targets.
- You have a Python 3 environment with PyYAML available
  (`verification/requirements.txt`).

---

## 10.2 The three things conformance establishes

1. **Behavioural conformance to the spec.** Your runtime
   produces the same observations as HE (§19's `≈_obs`) on
   each test in your declared profile. Empirical, finite.
2. **A declared profile claim.** Your manifest records the
   profile, sub-profile, features, expected_failures, and
   exemptions. Public, signable.
3. **A baseline report.** Your run output, archived, lets a
   third party reproduce your claim.

The result is a *signed*, *reproducible* statement that your
runtime is observationally equivalent to HE at the pinned
commit, modulo the declared exclusions.

---

## 10.3 Quick-start

If you just want to know "does my runtime pass the Kernel
suite":

```bash
cd /path/to/metta-specification
python3 verification/run-conformance.py \
    --target /path/to/your-runtime \
    --profile Kernel
```

The harness prints a summary at the end:

```
Profile: Kernel
Sub-profile: ST (default)
Features: (none)

Tests: 239 total
  passed:           215
  failed:            12
  skipped:            8
  expected_failure:   4

FAILED:
  T03-matching/032-occurs-check.metta — result-multiset mismatch
  T04-kernel/049-superpose.metta — exit code 137 (timeout)
  ...

Pass rate: 215/231 (excluding skipped) = 93.07%
```

If the failures are surprising, use
[`../conformance/06-interpreting-results.md`](../conformance/06-interpreting-results.md)
to triage. If you expect specific failures (HE-divergence,
not-yet-implemented features), record them in a manifest as
`expected_failures`.

---

## 10.4 The workflow

The recommended progression for a fresh runtime:

1. **Run Kernel/ST/no-features against your runtime.** Note
   failures.
2. **Triage failures.** For each failure, classify as:
   - bug in your runtime (fix it; rerun);
   - HE divergence the spec sides with HE on (your runtime
     is correct — file as expected_failure with HE-divergence
     reason);
   - HE divergence the spec sides against HE on (your
     runtime is correct, HE is the reference — file as
     expected_failure with §E.9 entry pointer);
   - test bug (rare; file an issue).
3. **Build a manifest.** Add the expected_failures from
   step 2. Re-run; the harness should now report all the
   anticipated ones as `expected_failure`.
4. **Move to Core (T05–T06).** Repeat steps 1–3.
5. **Move to Full (T07).** Repeat. Add features
   (`fileio`, `random`, `json`, `das`) one at a time;
   each adds its feature-gated test subset.
6. **If MT, run the MT subset.** T08 tests with sub_profile
   matching your declared sub-profile.
7. **Finalise the manifest.** Commit it alongside your
   runtime, tagged with the runtime version and the spec
   version.
8. **Optionally, write a vendor baseline report** per
   [`../conformance/09-vendor-baseline-reports.md`](../conformance/09-vendor-baseline-reports.md).
   This is a markdown file documenting each
   expected_failure for downstream auditors.

---

## 10.5 The manifest in 60 seconds

The full schema is in
[`06-conformance-profiles.md §6.3`](06-conformance-profiles.md#63-the-profile-manifest-profileyaml).
A minimal manifest for a Core/ST/no-features runtime:

```yaml
implementation_name: "MyMeTTa"
implementation_version: "0.0.1"
profile: "Core"
sub_profile: "ST"
features: []
he_baseline_commit: "3f76dc46"
expected_failures: []
exemptions: []
```

A typical Full/MT-Shared manifest with two known divergences:

```yaml
implementation_name: "MyMeTTa"
implementation_version: "0.5.0"
profile: "Full"
sub_profile: "MT-Shared"
features: ["random", "json", "fileio"]
he_baseline_commit: "3f76dc46"
expected_failures:
  - test: "T07-integration/021-pragma-scoping.metta"
    reason: "HE bug §E.9.U; this runtime implements spec §9.8.2 per-module scoping"
  - test: "T07-integration/038-circular-import.metta"
    reason: "HE bug §E.9.G; this runtime detects circular imports per spec §9.6"
exemptions: []
```

Pass to the harness via `--manifest profile.yaml`:

```bash
python3 verification/run-conformance.py \
    --target /path/to/my-runtime \
    --profile Full \
    --sub-profile MT-Shared \
    --manifest /path/to/profile.yaml \
    --json-report /tmp/my-runtime-report.json
```

---

## 10.6 Conformance testing vs. bisim proof

Conformance testing is **empirical**: it samples 463 specific
programs and checks behavioural equivalence with HE on each.
Strong evidence, not proof.

A bisim proof in the Rocq mechanization is **formal**: a
mechanically-checkable theorem that for *every* program, your
runtime's observations equal HE's. Stronger, mechanically-
checkable, optional.

The two are complementary. A mature runtime has both.

If you want a formal proof, switch to the
`../verification/` subtree. The recipe is at
[`../verification/06-bisim-proof-recipe.md`](../verification/06-bisim-proof-recipe.md).

---

## 10.7 Handling HE divergences

HE has known bugs. They are catalogued in
`spec/E-source-map.md §E.9` (~11 entries as of spec-3.0.4),
each classified as either:

- **(spec bug)** — the spec is wrong; HE is correct. The spec
  will be patched in a future version. Implementations follow
  HE.
- **(HE bug)** — HE is wrong; the spec is correct.
  Implementations should follow the spec, not HE. The
  conformance test still expects HE-style behaviour
  (because the test verifies you match HE's observable
  output); for these tests, implementations declare
  `expected_failure` with reason pointing at §E.9.

The spec's policy (per `../README.md` changelog for
spec-3.0.4) is to side with HE *except* where HE is
demonstrably buggy; in those cases, the spec keeps the
correct semantics and flags HE.

When your runtime correctly implements the **spec** (not HE),
you will fail the relevant conformance tests. Recording
those as `expected_failures` with reason "implements spec
§9.8.2 correctly; HE bug §E.9.U" is the right move.

---

## 10.8 Common conformance-checker mistakes

1. **Declaring the wrong sub-profile.** ST is the safest
   default. Declaring MT-Shared without thread-safe spaces
   wastes a manifest revision when MT-specific tests fail.
2. **Missing `--features`.** Tests for absent features will
   fail rather than skip if you do not declare them. Always
   list the features you support.
3. **Not pinning to the HE commit.** Conformance is
   meaningful only relative to a specific HE baseline.
   Record `he_baseline_commit: "3f76dc46"` (or whichever
   commit the spec is pinned to).
4. **Listing every test as expected_failure.** Manifests
   that declare 200 expected_failures are not useful: they
   either reflect a broken runtime or a misunderstanding of
   the failure mode. Investigate before adding.
5. **Not running the harness in CI.** The runtime evolves;
   the spec evolves; without CI, drift is silent. Consider
   running `verify-all.sh` in CI even if your runtime is in
   active development.

---

## 10.9 What to read next

- **You want to run the harness now.** Go to
  [`../conformance/05-running-the-harness.md`](../conformance/05-running-the-harness.md).

- **You want to interpret a failure report.** Go to
  [`../conformance/06-interpreting-results.md`](../conformance/06-interpreting-results.md).

- **You want to author additional tests.** Go to
  [`../conformance/07-authoring-tests.md`](../conformance/07-authoring-tests.md).

- **You want to publish a vendor baseline report.** Go to
  [`../conformance/09-vendor-baseline-reports.md`](../conformance/09-vendor-baseline-reports.md).

- **You want a formal bisim proof in addition to empirical
  evidence.** Go to
  [`../verification/06-bisim-proof-recipe.md`](../verification/06-bisim-proof-recipe.md).
