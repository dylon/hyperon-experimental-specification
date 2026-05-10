# 09 — Verification and Release

This document walks through the build and verification pipeline
for your bisim proof, then explains how to position the resulting
artefact as a public bisimilarity claim against MeTTa HE.

The pipeline consists of three steps:

1. **Build.** `make` compiles all `.v` files; failure means a
   syntactic / type error in your proof.
2. **Check no admits.** `make check-no-admit` verifies no
   `Admitted.` proofs exist and every `Axiom` has an
   `(* AXIOM-CITE: … *)` comment.
3. **Print Assumptions.** Coq's `Print Assumptions` vernacular
   reports the transitive closure of axioms and Parameters on
   which a theorem depends. The output is the *audit trail* of
   what your bisim assumes.

Once those three pass, you have a complete, mechanically-checked
bisim proof.

---

## 9.1 Build

The `mechanization/` directory has a Makefile that compiles
every `.v` file in the right dependency order (per
`_CoqProject`):

```sh
cd metta-specification/mechanization
make
```

If you've added a new file (e.g. `Examples/MyBisim.v`), you must
also add it to `_CoqProject` so the build knows about it:

```
$ cat _CoqProject
-Q . MeTTa
Atoms.v
Bindings.v
Grounded.v
Matching.v
Spaces.v
Modules.v
Kernel.v
Bisimilarity.v
Interpreter.v
Types.v
Determinism.v
PlanOrder.v
Turing.v
TypeSoundness.v
Adequacy.v
Examples/SmallSubLang.v
Examples/MyBisim.v       ◄── add your file here
```

Then re-run `make`. Common build failures and fixes:

- **"Universe inconsistency" / "Cannot guess decreasing
  argument"**: Your `step_I` definition may have a Coq
  termination-checker issue. Use the `Fixpoint` keyword for
  recursive definitions (or `Inductive` for relations) and
  explicit annotations.
- **"Expected term has type X but type Y was inferred"**: Your
  pattern matching probably has the wrong arity. Compare your
  rule against the corresponding HE rule in `Kernel.v`.
- **"Reference X was not found in the current environment"**:
  You imported a name that the mechanization renamed in a recent
  spec revision. Check `mechanization/PROOF_LOG.md` for renames.

For memory-safe builds (recommended for Linux developers
running on memory-constrained machines):

```sh
systemd-run --user --scope \
  -p MemoryMax=96G -p CPUQuota=1800% \
  -p IOWeight=30 -p TasksMax=200 \
  make -j1
```

This caps memory at 96 GiB (50% of a 192 GiB system) and forces
serial compilation, preventing OOM kills during proof
elaboration. Adjust the limits to your hardware.

---

## 9.2 Check no admits

The Makefile target `check-no-admit` enforces two invariants:

```sh
make check-no-admit
```

Output:

```
Checking no Admitted in any .v file...
OK: no Admitted
Checking each Axiom has a citation...
OK: every Axiom has a citation
```

The two checks are:

- **No `Admitted.`** in any `.v` file. `Admitted` accepts any
  goal as proven without checking; it is a development
  convenience that must not appear in the final mechanization.
- **Every `Axiom` has an `(* AXIOM-CITE: … *)` comment** on the
  line immediately preceding it. The comment must match the
  literal string `AXIOM-CITE:`.

If you see "FAIL: …" output:

- **`FAIL: Admitted` in `<file.v>:<line>`**: replace the
  `Admitted.` with a real proof (Qed-able tactic sequence) or
  with an `Axiom` declaration plus a citation comment. Do not
  ship code with `Admitted`.
- **`FAIL: <file.v>:<line>: Axiom without preceding AXIOM-CITE
  comment`**: Add `(* AXIOM-CITE: <citation> *)` on the line
  immediately above the `Axiom` keyword. The citation should
  identify the published proof.

For your bisim proof, you likely won't add new `Axiom`s
(your discharges of FFI axioms produce `Lemma`s, not new axioms).
If you *do* need an axiom (e.g. a host contract you cannot
prove in Coq), add the citation and document why discharge
isn't feasible.

---

## 9.3 Print Assumptions

Coq's `Print Assumptions` vernacular reports the transitive
closure of `Axiom`s and `Parameter`s on which a theorem depends.
This is the **audit trail** of your bisim claim.

For the worked example:

```sh
$ coqtop -Q . MeTTa
Coq < From MeTTa Require Import Examples.SmallSubLang.
…
Coq < Print Assumptions bisim_I_mini_HE_mini_unconditional.
Axioms:
Atoms.grounded_value : Type
Atoms.grounded_value_eq_dec :
  forall (g1 g2 : Atoms.grounded_value), {g1 = g2} + {g1 <> g2}
Grounded.gv_type : Atoms.grounded_value -> Atoms.atom
Grounded.gv_eq : Atoms.grounded_value -> Atoms.grounded_value -> bool
Grounded.gv_match : Atoms.grounded_value -> Atoms.atom -> list Bindings.subst_list
Grounded.gv_has_custom_match : Atoms.grounded_value -> bool
Grounded.execute : Atoms.grounded_value -> list Atoms.atom
                                       -> option (list (Atoms.atom * Bindings.subst_list))
Kernel.native_fn : list Atoms.atom -> option Atoms.atom
```

For the BISIM-MINI worked example, **no Coq axioms appear** —
only host-provided Parameters. This is because BISIM-MINI's R.2
cases all close by reflexivity or by `apply_subst_extend_merge_eq`
(which is itself Qed). Your bisim's `Print Assumptions` will
typically report:

- **The five FFI axioms** (`eq_gnd_refl`, `eq_gnd_sym`,
  `eq_gnd_trans`, `eq_gnd_congruent`, `gv_match_eq_compat`) if
  you didn't discharge them.
- **The seven HE-side axioms** (`local_confluence`,
  `newman_lemma`, `plan_order_independence`, `type_preservation`,
  `type_progress`, `adequacy_op_den`, `tm_encoding_correct`) if
  your R.2 transitively depends on them. (Most R.2 proofs are
  independent of these and don't trigger them.)
- **Host Parameters** (`grounded_value`, `gv_type`, `gv_eq`,
  `gv_match`, `gv_has_custom_match`, `execute`, `native_fn`,
  `grounded_value_eq_dec`).

What should NOT appear:

- **`Coq.Logic.*`** axioms (functional extensionality,
  proof-irrelevance, classical logic, choice). These are not
  used by the mechanization. If they show up, your proof is
  pulling in a non-constructive lemma you can probably rewrite.
- **`Admitted.`-derived axioms** (e.g. `Hypothesis_<name>`).
  Caught by `check-no-admit`, but in case it slips through,
  `Print Assumptions` reports them.
- **Random external libraries' axioms.** If you imported a
  third-party library, audit which axioms come with it.

---

## 9.4 Spot-checks

In addition to the build pipeline, consider these spot-checks:

### Quote-checking excerpts

If you wrote documentation referring to specific lines of
mechanization code, run `git diff` to ensure those lines haven't
shifted since the documentation was written. The documentation
files in `docs/verification/` follow the convention of citing
`mechanization/<file>.v:<line>` ranges.

### Compute-checking examples

Coq's `Eval compute in <expr>` evaluates a closed term and
displays the result. Useful for sanity-checking your `step_I`'s
behaviour:

```coq
Eval compute in
  step_I (Cfg [(Sym "foo", [])] [] []) ?.
```

This won't directly tell you the answer (you need to specify
the conclusion), but it does confirm your step relation
type-checks and produces the expected configuration shape.

### Conformance-test corpus

The `conformance/` directory contains MeTTa programs with
expected outputs. After your runtime is operational (separately
from the bisim proof), running it against the conformance tests
provides empirical validation that complements the formal
bisim. See `verification/run-conformance.sh` for the harness.

---

## 9.5 Positioning the bisim as a public claim

When you publish your bisim proof, the appropriate framing is:

> **<Your Runtime> v<X.Y.Z> is bisimilar to MeTTa HE 0.2.10
> under sub-profile ST.** Proof: see `Examples/MyBisim.v`,
> theorem `bisim_<runtime>_HE`. Build: `make` clean. Audit:
> `make check-no-admit` passes; `Print Assumptions
> bisim_<runtime>_HE` reports only the host Parameters and the
> 5 FFI contract axioms (cited).

The four key components of the claim:

1. **Version-anchored.** Reference *exactly* the MeTTa HE
   version your bisim targets (the spec is anchored to a
   specific HE git commit; cite the same).
2. **Profile-restricted.** State the sub-profile (typically
   ST). MT-claims need separate proofs.
3. **Audit-trail-complete.** Provide the `Print Assumptions`
   output so reviewers know what axioms your bisim assumes.
4. **Reproducible.** Provide build instructions; reviewers
   should be able to clone your repo and run `make` plus the
   verification commands themselves.

Optional but recommended:

- Cite the worked example at `Examples/SmallSubLang.v` so
  reviewers see the proof template you adapted.
- Cite this documentation directory so reviewers can navigate
  the mechanization without prior context.
- Document how to discharge each FFI axiom for your specific
  host (per `07-ffi-axioms-discharge.md`).

### Where the claim lives

Your bisim proof is a Coq file (`Examples/MyBisim.v`). The
claim itself — "X bisimulates HE" — is a Coq `Theorem`. The
mechanization carries no notion of "publication"; that's a
release-engineering concern. Typical practice:

- Include `Examples/MyBisim.v` in your runtime's source
  repository.
- Include the `metta-specification/mechanization/` directory
  as a Git submodule (or vendored copy).
- Add a CI job that runs `make` + `make check-no-admit` on every
  commit, ensuring the bisim doesn't bit-rot.
- In your runtime's README, state the bisim claim and link to
  the proof file.

### Negative results

If your bisim *fails* — i.e. you cannot close some R.2 case —
that is also informative:

- It means your runtime exhibits behaviour HE doesn't, or
  vice versa.
- The failing case identifies *exactly* the program shape
  where the runtimes diverge. This is more useful than a
  vague "incompatibility" claim.
- Document the failing case as an `expected_failure` in your
  runtime's release notes, matching the spec's
  §E.9.2-style "open implementation issues" format.

---

## 9.6 Connections to other artefacts

### `verification/verify-all.sh`

Located at `metta-specification/verification/verify-all.sh`. It
orchestrates several verification tasks:

- `xref-check.sh`: verifies cross-references in the spec
  resolve.
- `symbol-coverage.sh`: ensures every reserved symbol is in
  Appendix B.
- `he-coverage.sh`: inverse — flags HE symbols not in the spec.
- `check-mechanization.sh`: invokes `make` + `check-no-admit`
  on the mechanization.
- `run-conformance.sh`: runs the conformance test harness.

Vendors typically run their own subset of these. The
mechanization-only check is `check-mechanization.sh`.

### `conformance/`

Located at `metta-specification/conformance/`. Contains MeTTa
test programs with expected outputs. Used for empirical
validation of runtime behaviour. The bisim is a *formal*
guarantee; the conformance suite is a *empirical* check that
catches bugs in your `step_I` modelling (e.g. you described
your runtime's reduction incorrectly, but the bisim still went
through).

### `spec/19-bisimilarity.md`

The spec's prose definition of bisimilarity. `(§19.6)` states
the R.1–R.4 framework; `(§19.7)` is the BISIM-MINI worked
example as a spec object (the Coq mechanization is the
authoritative artefact, but the spec text serves as the human
introduction).

### `mechanization/PROOF_LOG.md`

Per-workitem record of every spec revision's mechanization
changes. Useful when you encounter a renamed lemma or revised
definition; check the log for the corresponding revision.

### `mechanization/README.md`

Top-level mechanization overview: build instructions, axiom
policy, file organization. Read once before adapting the worked
example.

---

## 9.7 Recap

The bisim proof's verification flow:

```
   Phase 1: Write step_I, R, R.1–R.4
                │
                ▼
   make (passes if proof type-checks)
                │
                ▼
   make check-no-admit
       │   • No Admitted.
       │   • Every Axiom has AXIOM-CITE.
                │
                ▼
   Print Assumptions bisim_I_HE
       │   • Only host Parameters + 5 FFI axioms (cited).
       │   • No Coq.Logic.*; no unfilled holes.
                │
                ▼
   Public claim:
       "<Your Runtime> v<X.Y.Z> is bisimilar to MeTTa HE 0.2.10
        under sub-profile ST. Proof: …"
```

When all three checks pass, your bisim is **mechanically
verified**: a third party can clone your repo, run `make`, run
`make check-no-admit`, run `Print Assumptions`, and confirm
your claim themselves. This is the strongest correctness
artefact a MeTTa runtime can produce.

---

This is the final document in the verification series. Index of
all documents:

```
   README.md                       — top-level reading guide
   01-introduction.md              — purpose and scope
   02-theoretical-foundations.md   — bisim theory
   03-mechanization-tour.md        — file-by-file
   04-r1-r4-framework.md           — proof obligations
   05-worked-example.md            — BISIM-MINI walkthrough
   06-bisim-proof-recipe.md        — phase-by-phase recipe
   07-ffi-axioms-discharge.md      — FFI contracts
   08-edge-cases.md                — non-easy paths
   09-verification-and-release.md  — this file
   glossary.md                     — terms reference
   citations.md                    — bibliography
   axiom-catalog.md                — 12 axioms detail
   diagrams/                       — ASCII / Unicode diagrams
```

Good luck with your bisimilarity proof.
