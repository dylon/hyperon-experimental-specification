# 09 — Vendor Baseline Reports

A **vendor baseline report** is a markdown file documenting
the result of running the conformance harness against a
specific vendor's MeTTa runtime, with each divergence from
HE classified by cause. The file is checked in alongside
the runtime; it is a public, reproducible record of the
runtime's conformance posture.

The template in this repository is at
`verification/mettatron-baseline-report.md`. This file walks
the template generically (treat it as
`<vendor>-baseline-report.md` for any vendor).

---

## 9.1 What a baseline report is

A baseline report is **not** the conformance harness's JSON
output. It is a higher-level **classification** of the
harness output: each divergence labelled by cause (vendor
bug, spec ambiguity, test bug, HE divergence the vendor
inherits) and accompanied by remediation notes.

The report serves three audiences:

- **Vendor maintainers** — a roadmap of what to fix.
- **Vendor users** — a public record of "what does this
  runtime actually conform to".
- **Spec reviewers** — feedback on which spec sections are
  ambiguous or which HE divergences are commonly inherited.

It complements but does not replace the JSON harness
output: the JSON is the *raw data*; the baseline report is
the *editorial interpretation*.

---

## 9.2 Template walkthrough

The template at
`../../verification/mettatron-baseline-report.md` is named
for MeTTaTron specifically; for a generic vendor, copy and
rename to `<vendor>-baseline-report.md`. The template's
sections:

### 9.2.1 Header

```markdown
# <Vendor> Conformance Baseline Report — spec-X.Y.Z

**Report date:** YYYY-MM-DD (regenerate when re-run).
**Spec version:** MeTTa-spec-X.Y.Z
**<Vendor> version:** TBD (or specific version + commit)
**HE baseline:** HE 0.2.10 (commit `3f76dc46`).
```

The four facts that anchor the report. **Always pin the
spec version and the HE baseline commit.**

### 9.2.2 Purpose

```markdown
## Purpose

This report documents the results of running the spec-X.Y.Z
conformance harness (`verification/run-conformance.py`)
against <vendor> at <build-location-or-commit>.

The goal is to identify <vendor> ↔ HE divergences,
classify each as one of:
1. **<vendor>-bug** — spec is correct, <vendor> needs
   fixing.
2. **spec-ambig** — spec needs clarification (file as
   §E.9 entry for the next minor release).
3. **conformance test bug** — test needs fixing.
```

State the scope unambiguously.

### 9.2.3 How to reproduce

```markdown
## How to reproduce this report

Prerequisites:
- Python 3.8+ for the harness
- <vendor> CLI binary

# 1. Build <vendor>:
cd <repo-path>
<build-command>

# 2. Run the harness:
cd /path/to/metta-specification
python3 verification/run-conformance.py \
    --target <built-binary-path> \
    --profile Kernel \
    --json-report /tmp/<vendor>-kernel-report.json

# 3. Run Core and Full:
... (similar)
```

The reproduction steps must be **executable verbatim** by
any reader. Pin commit hashes; specify Python and PyYAML
versions if they matter.

### 9.2.4 HE baseline section

```markdown
## HE baseline (reference)

The same harness invocation against HE 0.2.10 is the
baseline. Expected outcomes (per §E.9):

- **Kernel:** passes all T01–T04 tests except <list of
  expected-failures with §E.9 references>.
- **Core:** passes T05–T06 with exemptions for HE's specific
  pragma scoping divergence (§E.9.U): <list>.
- **Full:** passes T07 with DAS-feature-gated tests skipped
  if built without `das`.
```

Document HE's expected baseline. Vendors are compared
*against* HE, not against an idealised conformance — a
vendor that matches HE's known divergences is in-sync with
the reference.

### 9.2.5 Per-profile results

```markdown
## <Vendor> run: KERNEL profile

**Status:** TBD passed / TBD failed / TBD expected-failures /
TBD skipped out of TBD total.

| Test ID                           | Status     | Reason         | Classification     |
|-----------------------------------|------------|----------------|--------------------|
| T01-lexical/001-empty-program     | pass       |                |                    |
| T03-matching/032-occurs-check     | fail       | <reason>       | <vendor>-bug       |
| T07-integration/050-pragma-scope  | xfail      | HE bug §E.9.U  | HE-bug-divergence  |
| ...                               | ...        | ...            | ...                |
```

Per-test rows. Each `fail` row is a divergence; the
"Classification" column is the editorial decision (not from
the harness).

Repeat for Core and Full profiles.

### 9.2.6 Divergence classification taxonomy

```markdown
## Divergence classification

- **<vendor>-bug** — <vendor> diverges from the spec;
  requires a <vendor> patch to conform.
- **spec-ambig** — spec text does not uniquely determine
  the expected behaviour; add to §E.9 for the next minor
  release.
- **test-bug** — conformance test YAML is wrong; fix the
  test (file PR against `metta-specification`).
- **HE-bug-divergence** — both HE and <vendor> disagree
  with the spec, but HE's disagreement is already tracked
  at §E.9. <vendor> is in-sync with HE, not the spec.
```

Four categories cover every divergence. Each row in the
per-profile tables maps to exactly one.

### 9.2.7 Bisimilarity conclusion

```markdown
## Bisimilarity conclusion

Per §19.5, <vendor> is bisimilar with HE iff `run(<vendor>, P)
≈_obs run(HE, P)` for every `P` in the profile's
conformance suite.

Current state: <vendor> is bisimilar with HE on
profile <P>, sub-profile <SP>, features <F>, modulo the
expected_failures listed above.
```

Make the bisimilarity claim explicit and bounded.

### 9.2.8 Related

```markdown
## Related

- Rocq mechanization: `mechanization/` (formal proof
  framework).
- Spec §19.6: R.1–R.4 proof obligation template.
- Spec §E.9: tracked HE divergences.
```

Cross-references for readers.

### 9.2.9 Revision history

```markdown
## Revision history

- YYYY-MM-DD: Initial run against <vendor> v<X>.
- YYYY-MM-DD: Re-run against <vendor> v<Y>; X failures
  resolved, Y new failures.
- ...
```

Each re-run produces a new dated entry. Old entries are
preserved for trend analysis.

---

## 9.3 Generating the report from JSON output

The `--json-report` output is the input. A typical workflow:

```bash
# 1. Run harness
python3 verification/run-conformance.py \
    --target /path/to/runtime \
    --profile Full \
    --json-report /tmp/runtime-full.json

# 2. Extract failures
jq '.results[] | select(.status == "fail")' /tmp/runtime-full.json

# 3. Classify each failure (manual editorial decision):
#    For each, decide: <vendor>-bug, spec-ambig, test-bug,
#    HE-bug-divergence.

# 4. Populate the markdown table in the baseline report.
```

For high-failure runs (early-stage runtimes with hundreds of
failures), grouping failures by spec section (rather than by
test ID) makes the report more readable.

---

## 9.4 Updating the report over time

A baseline report is **not a one-time document**. Re-run
the harness:

- After each runtime change that may affect conformance.
- After each spec PATCH or MINOR release.
- On a schedule (weekly, monthly) for active runtimes.

Each re-run produces a new revision-history entry. The
report's "Status" sections update to reflect the latest
counts. Old failures that have been fixed move to a "Fixed
in vX.Y" section (or are removed; either is acceptable).

The recommended cadence: at least once per spec release.
Vendors with active development should run weekly in CI.

---

## 9.5 Submitting upstream

If your run reveals **spec-ambig** or **test-bug**
classifications, file issues against
`metta-specification` with:

- The test ID.
- The actual vs. expected output.
- Your interpretation (which way the spec should be
  clarified, or what the correct test output is).

The spec maintainers will incorporate corrections in the
next PATCH or MINOR release. See
[`../specification/11-versioning-and-extension.md`](../specification/11-versioning-and-extension.md).

If your run inherits HE-bug-divergences, the spec already
tracks them at §E.9; your report acknowledges them but does
not generate new spec issues.

If your run reveals **<vendor>-bugs**, those are internal
to your runtime; close them in your own issue tracker.

---

## 9.6 Common baseline-report mistakes

1. **Stale spec / HE baseline.** Re-pin both whenever you
   re-run.
2. **Aggregating without per-test detail.** A summary like
   "passed 90%, failed 10%" is less useful than a list of
   the specific failed tests.
3. **No classification.** A list of failures without
   classifications does not advance any of the four
   audiences.
4. **No reproduction steps.** The report should be
   reproducible by a third party with no prior knowledge of
   the runtime's build process.
5. **Reverse status semantics.** A test in `expected_failures`
   that PASSED is an "unexpected pass" — flag it; the
   manifest is stale.

---

## 9.7 Comparing two vendors

For multi-implementation testing (`spec/20-conformance.md
§20.8`), produce one baseline report per vendor and **diff**
them. A test that passes on one vendor but fails on another
is most informative:

- Both fail → likely an HE-divergence both inherit.
- One passes, the other fails → vendor-specific bug or
  spec-ambig the two interpret differently.
- Both pass → uninteresting (test is well-behaved on both).

The harness has no first-class diff mode; running two JSON
reports through `jq` and comparing is the typical workflow.

---

## 9.8 What to read next

- **Run the cross-reference tooling for additional
  validation.** Go to
  [`10-cross-reference-tooling.md`](10-cross-reference-tooling.md).
- **Run the orchestrator (verify-all.sh).** Go to
  [`11-orchestrator-and-mechanization-check.md`](11-orchestrator-and-mechanization-check.md).
- **For a formal proof to complement the empirical
  baseline.** Go to
  [`../verification/06-bisim-proof-recipe.md`](../verification/06-bisim-proof-recipe.md).
