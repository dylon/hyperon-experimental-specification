# MeTTa Language Specification

**Version:** MeTTa-spec-3.0.7
**Reference implementation:** [hyperon-experimental](https://github.com/trueagi-io/hyperon-experimental) at commit `3f76dc46` (2026-04 HEAD)
**Status:** Draft — a.k.a. "living spec" pending community review.

## Changelog

### spec-3.0.7 (2026-05-02)

**PATCH release.** Second-round audit follow-up to spec-3.0.6. The
spec-3.0.6 audit-driven correction itself underwent a second audit
which surfaced four small residual issues. spec-3.0.7 closes them.

**Spec text corrections:**

- §17.4 `das-set-param!` accepted-keys schema **expanded from 5 to
  25 keys** to match `metta-bus-client/src/properties.rs:162-205`'s
  `Properties::default` table verbatim. Five sections: Networking,
  Context, Query, Evolution, Link Creation. Each row carries the
  key name, `PropertyValue` variant, and default value.
- §17.4 `das-set-param!` adds a normative **value-parsing rule**
  capturing `PropertyValue::parse_str` (`properties.rs:50-59`):
  literal `"true"`/`"false"` → `Bool`; non-negative integer literal
  → `UnsignedInt`; negative integer → `Long`; float literal → `Double`;
  anything else → `String`. Cited at §E.9.2(CC) revision.
- §C.9 stdlib-error table — **removed** the misclassified
  `(Error (das-link-creation! …) Done)` row. The `Done` marker is a
  success-shape return atom, not an Error; its proper place is the
  §17.4 op spec, not the Errors table.

**Coq mechanization corrections (`mechanization/Distributed.v`):**

- Stale internal cross-reference at line 715 (in `causal_consistency`'s
  docstring) updated from `[barrier_includes_pre_barrier]` to
  `[barrier_extension_via_eventual_delivery]` to match the spec-3.0.6
  rename.
- The `barrier_observed` definition (introduced at spec-3.0.5) was
  dead code after the spec-3.0.6 theorem rename — no theorem still
  used it. Dropped at spec-3.0.7. The directional refinement
  scheduled for spec-3.1 will reintroduce it (or an equivalent VC-
  bound predicate) at the time the strengthened theorem is proved.

**Pre-existing issue noted (NOT addressed in spec-3.0.7):**

- `xref-check.sh` reports an unresolved `§07.2.3` reference at
  `spec/07-interpreter.md:127`. This pre-dates spec-3.0.5; tracked
  for a future patch.

### spec-3.0.6 (2026-05-01)

**PATCH release.** Audit-driven correction of spec-3.0.5. A
post-publication audit of the §17.4 per-op blocks against
`hyperon-experimental` `lib/src/metta/runner/builtin_mods/das.rs`
revealed that 9 of 11 DAS-op signatures in spec-3.0.5 incorrectly
asserted a leading `SpaceType` parameter that HE does NOT accept.
HE's grounded ops carry shared `Properties` via
`Arc<Mutex<Properties>>` captured at `DasModLoader::load_tokens`
time and therefore omit a per-call space argument. The audit also
identified two broken conformance tests (T07/030 and T07/031), an
unsound (but unused) Coq axiom, and several finer points worth
documenting. spec-3.0.6 closes these gaps without altering normative
requirements that previously-conforming implementations meet.

**Spec text corrections (§17.4):**

- New normative paragraph: **Type-registration architecture**.
  Documents HE's shared-`Properties` pattern as the normative
  arrangement for DAS ops; only `new-das!` returns a `SpaceType`.
- New normative paragraph: **Eager-I/O note**. `new-das!` MAY
  perform socket binding and join-network thread spawn at execute
  time; conformance tests touching it SHOULD tolerate transient
  bind/connect failures.
- **Per-op signatures corrected** for `das-join-network!`,
  `das-services!`, `das-service-status!`, `das-set-param!`,
  `das-get-params!`, `das-create-context!`, `das-evolution!`,
  `das-link-creation!`. Changes are arity-only realignments to match
  HE's registered types (verified at `das.rs:84-590`); no semantic
  meaning changes. `das-create-context!`'s first parameter type
  corrected from `Symbol` to `String` per HE `das.rs:428-433`.
- **`das-set-param!` accepted-keys schema** added: documents the
  five canonical parameter keys (`HOSTNAME`, `PORT_LOWER`,
  `PORT_UPPER`, `KNOWN_PEER_ID`, `max_answers`) that HE's
  `Properties::default` table accepts.
- **`causal_consistency` mechanization disclaimer** added: the Coq
  proof in `mechanization/Distributed.v` mechanizes a positional-
  disjunction form of §21.3.1.4 clause 2; the directional refinement
  is scheduled for spec-3.1.

**§E.9.2 entries updated:**

- (X) — severity raised MEDIUM → **HIGH**. Bare-symbol type at
  `das.rs:530` breaks all type-driven dispatch (§07.9), not only
  introspection.
- (Z) — wording broadened. `host_id_from_atom`
  (`metta-bus-client/src/lib.rs:250`) accepts any atom whose
  `Display` form (after paren stripping) reduces to
  `host:port[-portRange]`, including nested Expressions and Symbols.

**§E.9.2 entries added:**

- (CC) — `das-set-param!` panics on unparseable value text.
  `das.rs:363` calls `PropertyValue::parse_str(...).unwrap()`.
  Severity MEDIUM. Should surface as `(Error … IncorrectArgument)`
  per §C.7d.
- (DD) — `new-das!` is not lazy. `metta-bus-client/src/lib.rs:226-247`
  and `service_bus_singleton.rs:60-78` synchronously bind sockets
  and spawn the join-network thread. Severity MEDIUM (test-flakiness;
  spec-3.0.6 §17.4 normative paragraph clarifies this).
- (EE) — `das-link-creation!` execute returns the Atom expression
  `(das-link-creation! Done)`, not Unit
  (`metta-bus-client/src/lib.rs:223`). Severity NONE (informational
  divergence from prior `(->)` return-type claim).

**Coq mechanization corrections (`mechanization/Distributed.v`):**

- **`crdt_commutativity` axiom dropped.** The axiom statement was
  unsound on the list model (`s ++ [a] ++ [b]` ≠ `s ++ [b] ++ [a]`
  for distinct `MAdd`s), and the `das_convergence` proof did not
  invoke it. Header comment updated to list two cited axioms
  (`vc_antisymmetry_unique`, `fair_link_completeness`).
- **`barrier_includes_pre_barrier` renamed to
  `barrier_extension_via_eventual_delivery`** to match the proof's
  actual content. The original name implied a directional barrier
  guarantee that the proof did not establish (the `_Hbarrier`
  hypothesis was unused). The strengthened directional form is
  scheduled for spec-3.1. `verification/check-mechanization.sh`
  required-theorems list updated.
- **New Qed-proven `vc_max_pw` lemmas**: `vc_max_pw_comm`,
  `vc_max_pw_le_l`, `vc_max_pw_le_r`, `vc_max_pw_assoc`,
  `vc_max_pw_mono`. Routine inductions over list length using
  `Nat.max_*`. Required for any future directional-barrier proof.

**Conformance tests corrected:**

- T07/027, 028 — drop the spurious `&das` argument from
  `das-set-param!` (HE arity is 1, not 2); drop the
  `bind! &das (new-das! …)` line (the unknown-key check works
  against the default `Properties` table without singleton init).
- T07/030 — rewrite to call `(das-get-params!)` with zero args (was
  calling with `&das`, would fail HE's `args.len() != 0` check).
- T07/031 — split into two tests:
  - `031a-das-service-status-uninitialized` (NEW name; replaces 031):
    no `new-das!`, asserts `"ServiceBusSingleton not initialized!"`.
    Genuinely network-free.
  - `031b-das-service-status-unregistered` (NEW): with `new-das!`
    first, asserts `ServiceNotRegistered`. Network-light (eager I/O
    via `new-das!`).
- T07/032 (NEW) — `das-get-params-error-with-arg`: covers the
  "expects no arguments" Error path.

**Tests left unchanged**: T07/023, T07/029, T08/300, T08/301, T08/302
were verified correct by the audit.

### spec-3.0.5 (2026-05-01)

**PATCH release.** Workstream H follow-up: Distributed Atomspace
(DAS) gap closure. The spec-3.0.4 audit identified DAS as carrying
the largest spec-vs-HE gap of any module — `das-barrier!` and the
§21.3.1 vector-clock / EVENTUAL-L-SPACE / DAS-CONVERGENCE machinery
were normatively specified but unimplemented in HE; conformance test
slots `T08/300-302` were import-only stubs; the §17.4 per-op blocks
were one-liners; no Coq mechanization existed; and several HE
behaviours (malformed `das-link-creation!` type, 5-second
`das-service-status!` block, `das-helpers!` Error-on-unknown,
`new-das!` Expression-arg widening) were undocumented in §E.9.2.
This release closes those gaps without altering normative
requirements that previously-conforming implementations meet — every
change is either an §E.9.2 addition (HE divergence flag), a
per-op template expansion of an already-required op, or a new
verification artifact. PATCH bump per §0.4.

**Spec text additions (§17.4, §B.3, §C.7k, §C.10.1):**

- §17.4 — **Distributed-semantics scope paragraph** acknowledging
  that the §21.3.1 model lives in the underlying transport library
  (`metta-bus-client` for HE), not in HE source. Cross-refs §E.9.2(W).
- §17.4 — **Per-op normative blocks expanded to §00.11 template**
  for `das-join-network!`, `das-services!`, `das-get-params!`,
  `das-create-context!`, `das-evolution!`, `das-link-creation!`,
  `das-helpers!` (signatures, arity, semantics, errors table,
  side-effects, examples, source references).
- §17.4 — **`das-helpers!` sub-op catalog** is now normative; the
  canonical `sleep` sub-op is documented; unknown sub-ops yield
  Error (not NotReducible — corrects an earlier draft, see §E.9.2(BB)).
- §17.4 — **`das-service-status!` blocking semantics**: MAY block;
  bound MUST be bounded; SHOULD be configurable.
- §17.4 — **`das-set-param!` errors restated in 4-element form**
  (`(Error … BadDasParam <key>)`); HE's 3-element form documented at
  §E.9.2(Y).
- §17.4 — **`new-das!` argument-shape widening clause** authorizing
  Expression-wrapped endpoints (`(host:port-range)`); see §E.9.2(Z).
- §B.3 — **`BadDasParam`** added to special-error-symbols table.
- §C.7k (NEW) — **`BadDasParam` error-code definition** (4-element
  preferred form; HE 3-element form noted as conforming under
  §C.1.1).
- §C.9 — Stdlib-error table extended with `BadDasParam` 4-element
  form and `das-helpers!` "Helper function … not found" error.
- §C.10.1 — Roster extended with `(: BadDasParam ErrorDescription)`.

**§E.9.2 entries added (V–BB):**

- (V) `das-barrier!` is unimplemented in HE (HIGH for MT users; LOW
  for HE 0.2.10 sub-profile ST). HE registers no `das-barrier!`
  token. Test `T08/301` marked `expected_failures` against HE.
- (W) HE delegates DAS distributed semantics to the external
  `metta-bus-client` crate (SCOPE NOTE). Conformance auditors MUST
  audit the transport library at its pinned commit.
- (X) `das-link-creation!` registers a malformed type atom
  (`Atom::sym("LinkCreationDas")` instead of an arrow type;
  MEDIUM severity).
- (Y) `das-set-param!` errors are unstructured 3-element strings
  (LOW; semantic equivalence holds, only introspection ergonomics
  differ).
- (Z) `new-das!` accepts Expression atoms via stringification (LOW;
  authorized by §17.4 widening clause).
- (AA) `das-service-status!` hardcodes a 5-second block (LOW; bound
  is satisfied; configurability SHOULD is unmet).
- (BB) `das-helpers!` returns Error on unknown sub-ops, not
  NotReducible (LOW; spec correction, no HE bug).

**Coq mechanization (`mechanization/Distributed.v`, NEW):**

- Mechanizes §21.3.1 distributed-space semantics with replica state
  machine, vector clocks, mutation events, and causal-deliverability.
- Six Qed-proven theorems: `eventual_delivery`, `causal_consistency`
  (positional-order form), `no_global_snapshot`, `read_own_writes`,
  `barrier_includes_pre_barrier`, `das_convergence`.
- Three cited axioms: `crdt_commutativity` (Shapiro et al. 2011,
  CRDT survey), `vc_antisymmetry_unique` (Lamport 1978, logical
  clocks), `fair_link_completeness` (Mattern 1989, causal delivery).
- Zero `Admitted`; passes `make check-no-admit`.
- `_CoqProject` extended; `verification/check-mechanization.sh`
  extended with required-theorem-presence check.
- Hb-directional refinements of `causal_consistency` and the
  cross-replica observable form of `das_convergence` are deferred
  to spec-3.1 alongside the global FIFO-log invariant they share.

**Conformance tests (`conformance/T07-integration/`,
`conformance/T08-concurrency/`):**

- T07/027 (NEW) — `das-set-param-unknown-key`: BadDasParam path
  (network-free).
- T07/028 (NEW) — `das-set-param-malformed-pair`: arity error
  (network-free).
- T07/029 (NEW) — `das-helpers-unknown`: Error-on-unknown-sub-op
  (network-free).
- T07/030 (NEW) — `das-get-params-smoke`: Unit-return + stdout
  (network-free).
- T07/031 (NEW) — `das-service-status-unregistered`:
  ServiceNotRegistered path (network-free; ~5 s wall-clock).
- T08/300 (REPLACED) — `das-single-replica`: real add/match smoke
  (network-required).
- T08/301 (REPLACED) — `das-converged-bisimilarity`: real
  `das-barrier!` test marked `he-expected-failure`.
- T08/302 (REPLACED) — `das-mid-flight-divergence`: real pre-barrier
  observation with `expected_outcome: any-of`.

**Profile manifest (`conformance/profile-*.yaml`, NEW):**

- `profile-full.yaml` — encodes the HE 0.2.10 expected-failures
  roster: `T05-typing/049-error-description-declared`,
  `T07-integration/025-circular-import-raises-error`,
  `T07-integration/050-pragma-scope-isolated`,
  `T07-integration/052-pragma-shadow`,
  `T08-concurrency/133-distributed-space-subtype`,
  `T08-concurrency/301-das-converged-bisimilarity`. Consumed by
  `harness.py:load_expected_failures` (line 109).
- `profile-core.yaml` — single entry: T05/049 (ErrorDescription).
- `profile-kernel.yaml` — empty roster; HE has no Kernel divergences.

**Tooling fixes (`verification/`):**

- `run-conformance.sh` — Full profile now includes `T08-concurrency`
  (was omitted); added deprecation banner pointing to the Python
  harness.
- `he-coverage.sh` — added explicit DAS module symbol audit that
  surfaces drift even when the umbrella `das-*` entry would hide it.
- `check-das-conformance.sh` (NEW) — convenience wrapper running
  the DAS-tagged subset of conformance tests with jq post-filtering.
- `check-mechanization.sh` — added theorem-presence check for the
  six required §21.3.1 theorems; verifies `Distributed.vo` was built.

**Pragma scoping placeholders (T07/050-053).** These were flagged
in the audit; multi-module pragma testing requires a fixture-
directory convention not yet supported by the harness. Deferred to
spec-3.0.6; both 050 and 052 listed in `profile-full.yaml`'s
`expected_failures` so they don't block conformance status.

### spec-3.0.4 (2026-04-27)

**PATCH release.** Eleven parallel HE-source audits (§04 matching,
§05 spaces, §06 kernel, §07 interpreter, §08 type system, §09 modules,
§10 runner, §11–§16 stdlib, §17 builtins, §18 FFI, §21 concurrency)
identified ~20 spec-vs-HE discrepancies. Per the policy "align spec
with HE except where HE is buggy", the following spec changes
realign with HE; HE bugs are flagged in §E.9.2 without modifying HE.

**Spec alignments to HE (this release):**

- §6.1.3 kernel config is now a 3-tuple `⟨P, F, Σ⟩`. Module context
  μ is **runner-level state**, not kernel-level. HE's
  `interpret_step` carries no module context; module state lives at
  runner level.
- §7.5 M-EXPR-RESOLVE now specifies tuple-first dispatch order
  (matches HE's `Box::new(tuple.chain(func))` in
  `interpreter.rs:1185`).
- §13 `pow-math` now always returns Float (IEEE 754); aligns with
  HE's universal f64 conversion. Earlier Integer-preservation
  variant was over-specified.
- §5.10 iteration order is now implementation-defined.
  Multi-set/non-deterministic result semantics make iteration order
  unobservable for well-formed programs.
- §1.3 comment terminator is now LF (U+000A) only. CRLF works
  because LF still terminates; bare CR does not. Aligns with HE's
  `parse_comment`.
- §9.8.2 pragma scoping clarified as runner-level (not kernel-level)
  per the §6.1.3 revision; semantics unchanged from spec-3.0.
- §19.7 BISIM-MINI runner-state agreement clause for module
  contexts; kernel-level R unchanged from §6.1.3.

**HE bugs flagged (§E.9.2 entries unchanged or amended):**

- (A) `file-write!` panics on OS failure.
- (B) `file-seek!` silently discards errors.
- (G) Circular-import detection unimplemented.
- (K) `ErrorDescription` type declaration missing.
- (M) `pragma!` validates only `max-stack-depth`.
- (N) DAS errors use 3-element message-prefix form.
- (U) Pragma scoping is runner-global flat, not per-module
  parent-fallback. (Reaffirmed for spec-3.0.4 architecture.)

**Coq mechanization fixes (parallel work in `mechanization/`):**

- A1: Matching.v's `match_atoms_fuel` Gnd × Gnd uses `gv_eq` (not
  Leibniz) — matches HE.
- A2: `gnd_match_pure` axiom (logically redundant with Coq
  congruence) replaced with `gv_match_eq_compat` (the actual spec
  §18.6.0 item 4 contract).
- A3: 5 new genuine FFI consumer lemmas in Matching.v that
  load-bear the FFI axioms in real proofs.
- A4: Trivial alias lemmas and `chain_cont_R_mini` orphan deleted.
- A5: `Cfg` reverted to 3-tuple ⟨P, F, Σ⟩; cascade across 6 .v
  files. `top_config` retains μ.

See `mechanization/PROOF_LOG.md` for per-fix details.

### spec-3.0 (2026-04-26)

**MAJOR release.** Ninth-pass review against HE `3f76dc46`. Comprehensive
closure of eleven bisimilarity-proof-blocking gaps identified during the
spec-2.3 review and validated against the planned MeTTaTron
(`/home/dylon/Workspace/f1r3fly.io/MeTTa-Compiler/`) and MeTTaIL
(`/home/dylon/Workspace/f1r3fly.io/mettail-rust/`, MeTTa-side spec TBD)
alternative implementations.

This is a **MAJOR** bump per §0.4 versioning policy because:
- Workstream D (pragma scoping, §9.8.2) tightens per-module + parent-fallback;
  runner-global implementations (including HE 0.2.10) are now non-conformant
  on this specific point, tracked at new §E.9.2(U).
- Workstream I-1 (parser recovery, §1.7.1) pins to stop-on-first-error;
  best-effort implementations were previously conformant and are now not.
- Workstream C-5a pins space iteration order to insertion order
  (§5.10); was previously implementation-defined.
- Workstream E pins type-synthesis combination order (§8.7.6); was
  previously unspecified.

**Tier-1 — spec-tightening changes (MAJOR-bump-qualifying):**

- §9.8.2 — **per-module pragma scoping with parent-fallback** (Workstream D).
  New rule E-PRAGMA-LOOKUP; HE's runner-global behavior logged at §E.9.2(U).
- §1.7.1 — **parser recovery pinned to stop-on-first-error** (Workstream I-1).
  Best-effort tooling mode MAY exist but MUST NOT be the default and MUST
  NOT be active during conformance tests.
- §8.7.6 — **type-synthesis combination order pinned** (Workstream E):
  left-to-right over alternatives, depth-first over sub-terms. §8.7.6b
  permits parallel synthesis iff intermediate errors are suppressed.
- §5.10 — **space iteration order pinned to insertion order** (Workstream
  C-5a). `get-atoms` and `match` enumerate in add-order.
- §3.3.2 — **fresh-variable counter discipline** (Workstream C-5b):
  per-runner, monotonic, atomic under MT; allocation order non-observable.
- §18.6.0 — **grounded-equality congruence requirements** (Workstream C-5c):
  reflexivity, symmetry, transitivity, compatibility with `match_` and
  `serialize`. HE's `Number` satisfies these; new types MUST too.

**Tier-2 — new normative content (spec additions, non-bump-qualifying if
additive):**

- §07 — **top-level interpreter rewritten as formal SOS** (Workstream A).
  ~25 new inductive rules (`M-METTA-*`, `M-EXPR-*`, `M-FUNC-*`, `M-CAST-*`,
  `M-CALL-*`, `M-CHECK-*`), including the bridge rule
  `M-METTA-INVOKE-KERNEL` connecting §07 to §06. Pseudocode retained as
  informative algorithmic gloss.
- §4.15 — **fresh variables in error atoms** (Workstream C-5b): requires
  α-normalization at the observation boundary.
- §4.16 — **custom-matcher purity** (Workstream I-2): matchers MUST be
  pure functions of their inputs; no mutation, no I/O, no external state,
  no fresh-variable allocation.
- §17.4 + §21.3.1 + §21.13.5 — **DAS distributed semantics formalized**
  (Workstream H): replica state machine with vector clocks,
  EVENTUAL-L-SPACE rule, `das-barrier!` primitive, convergence guarantee
  DAS-CONVERGENCE.
- §19.7 — **worked bisimilarity proof example** (Workstream G): ~250-line
  concrete demonstration of R.1–R.4 for the MeTTa-Mini sub-language. The
  proof is mechanized in `mechanization/Examples/SmallSubLang.v`.

**Tier-3 — new infrastructure (non-normative but supporting):**

- **Appendix H** — bundled `stdlib.metta` verbatim (Workstream F). ~1500
  lines of normative MeTTa source code. `verification/he-coverage.sh`
  extended to diff Appendix H against HE.
- `mechanization/` — **Rocq 9.x formalization** (Workstream B). Files:
  `Atoms.v`, `Bindings.v`, `Matching.v` (with D-MATCH-DEC proof), `Spaces.v`,
  `Kernel.v` (eval, chain, unify), `Bisimilarity.v` (simulation framework),
  `Examples/SmallSubLang.v` (BISIM-MINI proof). **Zero `Admitted`** per user
  constraint; citably-justified axioms only. Build with
  `cd mechanization && make`. Verify with
  `./verification/check-mechanization.sh`.
- `verification/run-conformance.py` — **Python reference harness**
  (Workstream J). YAML loader, α-equivalence comparator (using
  `conformance_harness/alpha.py`), multiset comparator, profile filter,
  JSON report output. Replaces the shell stub at
  `verification/run-conformance.sh`.
- `verification/check-mechanization.sh` — new verification script.
- `verification/mettatron-baseline-report.md` — MeTTaTron validation
  template (Workstream K). Actual validation run deferred until
  MeTTaTron's CLI stabilizes.

**Appendix E §E.9.2 additions.**
- New entry (U): **Pragma scoping is runner-global, not per-module.**
  HE 0.2.10's runner-wide settings table diverges from the new §9.8.2;
  severity MEDIUM. Conformance tests `T07-integration/050, 052` marked
  `expected_failures` against HE.

**New conformance tests (nominal; placeholders in harness manifest until
authored):**
- `T01-lexical/037` — fresh-variable determinism (§4.15).
- `T03-matching/067-073` — space iteration + matcher purity (§5.10, §4.16).
- `T05-typing/054-056` — synthesis enumeration order (§8.7.6b).
- `T06-stdlib/200-205` — space iteration order (§5.10).
- `T06-stdlib/210` — grounded-eq congruence (§18.6.0).
- `T07-integration/050-053` — per-module pragma scoping (§9.8.2).
- `T08-concurrency/300-302` — DAS barrier + convergence (§21.13.5).

**Explicitly out-of-scope (future work, NOT mechanized in spec-3.0 per
user constraint on admissions):**
- `D-DET-MOD-PERM` (§D.1) — determinism modulo permutation.
- `D-PLAN-ORDER` (§D.2) — plan-order independence.
- `D-TURING` (§D.3) — Turing-completeness.
- `D.5` restricted type soundness.
- `§G.5.1` adequacy theorem.

These are stated informally in the spec; their Rocq mechanization is
deferred to spec-3.1.

### spec-2.3 (2026-04-26)

Eighth-pass review against HE `3f76dc46`. Minor release: closes
three critical semantic gaps (Tier 1), five major observable
under-specifications (Tier 2), and three prose / cross-reference
corrections (Tier 3). Backward-compatible for all prior
sub-profile ST implementations conforming under spec-2.2; two of
the Tier-2 clarifications (§5.6.1 branch-serialization rule and
§4.5a recursion into grounded atoms) may tighten bisimilarity
expectations for alternative implementations that previously did
not guarantee these properties. HE satisfies both strictly.

**Tier-1 — factual corrections (3 fixes).**

_Matching (§04):_
- §4.7a.0 new: formal definition of `representative(y, V, θ)`, the
  auxiliary used in the §4.7a pseudocode at the "rename to class
  representative" branch. Previously undefined; derived from HE's
  `rename_var` (`hyperon-atom/src/matcher.rs:748-759`). Iteration
  order over class members is non-observable per §19.2.

_Interpreter (§07):_
- §7.3 `type_cast` pseudocode cleaned up: the iteration variable
  over `match_types`'s return (a BindingsSet) is renamed from `m`
  to `θ'` and the loop variable from `matches` to `match_set` for
  type clarity. Normative note added: implementations MUST NOT
  collapse the multiset.

_Atoms (§03):_
- §3.3.1 new: normative Variable-ID exhaustion policy. ID domain
  MUST be ≥ 64-bit unsigned. On counter saturation, implementations
  MUST either abort the runner with a diagnostic or transparently
  widen to a larger scheme; they MUST NOT silently reuse a
  previously-emitted ID. Tracked as HE bug §E.9.2(T).

**Tier-2 — major under-specifications (5 fixes).**

- §6.1.3 new: formal record schema for the module context `μ`
  (`⟦ module_id, tokenizer, pragma_table, space_ref, import_chain ⟧`),
  with propagation rules and the set of mutating rules
  (`E-IMPORT`, `E-PRAGMA-SET`, `E-MODULE-ENTRY`). §6.1.3 "Initial
  and final configurations" renumbered to §6.1.4. Informal §6.1
  bullet at the module-context line now cross-references §6.1.3.
- §5.6.1 new: intra-directive branch-scheduling rule under
  sub-profile ST. Mutations issued by distinct non-deterministic
  branches within a single directive MUST NOT interleave on the
  same space; either branch's mutations entirely precede or
  entirely follow the other's. Under MT-Shared/MT-Partitioned,
  §21.7 happens-before governs. Cross-reference added from
  §19.1.3.
- §2.9 variable Display form tightened: `$name#ID` for ID > 0 is
  canonical and MUST round-trip via `VariableAtom::parse_name`.
  Expression round-trip contract clarified for all-Symbol and
  all-ID-0-variable expressions.
- §4.5a new: formal `fv(·)` (free-variables) definition with
  `fv_gnd(g)` clause for grounded atoms (via `iter_variables`).
  §4.5a.3 requires `has_loops`, `narrow_vars`, and
  `apply_bindings_to_atom_and_retain` to recurse into grounded
  atoms via `fv_gnd`. §4.5a.4 flags the bisimilarity implication:
  implementations that skip grounded traversal could retain
  dangling references in propagated atoms.
- §4.1.1 and §4.3.3 custom-matcher determinism: "same inputs"
  is now defined as structural (`eq_gnd`) equality on the grounded
  receiver AND α-equivalence (§4.8.2) on the partner. Matchers
  keyed on variable IDs are explicitly non-conforming.

**Tier-3 — minor prose and cross-reference corrections (3 fixes).**

- §A.3 BNF grammar: `GROUNDED` nonterminal renamed to
  `GROUNDED-ATOM` and formulated as `TOKENIZED(WORD) |
  TOKENIZED(STRING)` to distinguish lexical layer from atom-kind
  layer. `SYMBOL` renamed to `SYMBOL-ATOM` for parallel
  disambiguation. Explanatory note added about the grammar's
  non-context-free nature (atom-kind via runtime tokenizer lookup).
- §F glossary: `Variable atom` split into `Variable (atom kind)`
  and `Variable (meta-type)` distinct entries. Deprecated alias
  retained for older cross-references.
- §0.5.3 judgment key: `a ≡α b`, `θ ∈ (θ₁ ⊕ θ₂)` premise form,
  `[failure]` convention, and merge left-associative-fold rule all
  added. §4 M-EXPR-EXPR rule rewritten to use the `∈` premise
  form, consistent with §0.5.3.

**Appendix E §E.9 extended.**
- §E.9.2 gains one new HE bug entry `(T)`: variable ID counter
  does not detect saturation. Severity LOW (unreachable in
  practice).

**New conformance tests (7 total).**
- T01-lexical/036-variable-print-roundtrip (Full-profile;
  informational).
- T03-matching/063-narrow-retain-class-representative.
- T03-matching/064-narrow-retain-no-representative-value.
- T03-matching/065-narrow-into-grounded-bindings (informational).
- T03-matching/066-custom-matcher-alpha.
- T05-typing/053-type-cast-multi-alt.
- T08-concurrency/002-st-branch-serialization (ST sub-profile).

### spec-2.2 (2026-04-25)

Seventh-pass review against HE `3f76dc46`. Minor release: closes
nineteen critical semantic gaps (Tier 1), fifteen major observable
under-specifications (Tier 2), and approximately twenty-six minor
prose and cross-reference corrections (Tier 3). Backward-compatible
for ST implementations under spec-2.1; the type-system correction
(§8.5.0b) may tighten bisimilarity expectations for implementations
that previously matched the spec literally.

**Tier-1 — factual corrections (19 fixes).**

_Lexical / syntax (§01, §02, §A):_
- §1.4.2 HE REJECTS unknown string escapes (not "preserves
  literally" as earlier drafts claimed).
- §1.4.3, §A.4 variable tokens include `;` as an ordinary body char;
  comment recognition is suppressed inside a variable name.
- §1.7.1 HE uses stop-on-first-error recovery, not best-effort.
- §1.6.4 `&self` added to the default tokenizer entry list.
- §01.4.5, §02.3.1 `!` is recognised at the runner level by exact
  equality against `EXEC_SYMBOL`; `!foo` (no whitespace) is a single
  symbol, not an eval directive. Complete dispatch table added.

_Kernel, interpreter, types (§04, §06, §07, §08):_
- §8.5.0 distinguishes the atom-level `match_reducted_types` from
  the interpreter-level `match_types`; the latter recognises `Atom`
  as a wildcard. TMATCH-ATOM-LEFT / TMATCH-ATOM-RIGHT reinstated on
  the interpreter path.
- §4.7a new: `apply_bindings_to_atom_and_retain` — the combined
  in-place substitute-rename-drop operation used at frame exit.
- §6.3.2 rewritten to reference §4.7a.
- §6.6.2a new: E-CHAIN-VAR-PROPAGATE — chain completion extends
  parent frame's `vars` set.
- §7.3 rewritten: `type_cast` absent-type rule corrected — returns
  singleton success for `%Undefined%` candidates, not empty list.

_Modules, runner (§09, §10):_
- §9.2.1a bare-name resolution: relative-first, catalog fallback.
- §9.4.1, §9.4.2 ModuleLoader trait signature regenerated from HE
  source including `Debug + Send + Sync` bound, borrowed `PkgInfo`,
  `Result<Resource, String>` return for `get_resource`, `pkg_mgmt`
  feature gate on `prepare`, and `Resource` enum.

_Stdlib (§11–§16):_
- §11.7 `if-empty` removed (unimplemented in HE); use
  `(if-equal $x Empty ...)`.
- §11.6 `==` returns `False` on cross-type args (not Error).
- §12.4 `index-atom` negative indices are out-of-bounds
  (not wrap-around).
- §12.10 `get-type` returns `Empty` (not `()`) on no-valid-type.
- §13.5 math-op return types are `Number` (not `Float`).
- §15.3, §16.1.3, §16.2 `atom_to_string` strips quotes from `Str`
  atoms; `println!` uses `atom_to_string` while `trace!` uses
  `Display`. The asymmetry is now normative.

_Builtin modules, FFI (§17, §18):_
- §17.4 DAS ops expanded with per-op blocks including arity,
  signature, errors, examples.
- §18.13.1 C FFI `display` signature corrected to buffer-and-length.
- §18.13.2 C FFI `gnd_t.typ` embedded by value (not pointer).

**Tier-2 — major under-specifications (15 fixes).**

- §7.8.1 new: `metta_call_return` 4-branch dispatch table.
- §7.2.1 new: `set_evaluated` self-evaluation guard; mark only when
  result equals original.
- §8.10.2 `validate_atom` is universal ("all valid"), not existential.
- §14.4 `get-atoms` declared signature `(-> SpaceType Atom)`.
- §9.10.1 `stdlib`/`corelib` duality precondition: only when an
  explicit stdlib loader is supplied.
- §10.9 add-mode type-check errors TERMINATE (third error class).
- §9.8.1, §C.7h `pragma! sub-profile` validation tracked as §E.9.2(M).
- §C.3 `change-state!` added as `BadArgType` producer.
- §12.8 `min-atom`/`max-atom` return Float even for Integer inputs.
- §17.3 JSON `null` special-case; `dict-space` uses `add-reducts`
  over `(key value)` pairs (not `(: key value)`).
- §C.10.1 new: complete roster of error-code `ErrorDescription`
  declarations; §E.9.2(K) expanded.
- §5.8.4 strengthened: distinct observer lists per DynSpace handle.
- §10.14.1 trailing bare `!` at EOF: silent termination, no output.
- §6.5, §G.3.2, §G.3.10 `evalc`/`(metta …)` do NOT rebind
  `(context-space)` — only the query-lookup space is affected.

**Tier-3 — minor prose and cross-reference corrections.**

- §6.3.1 cross-reference `§6.4.2` → `§6.4.4` fixed.
- §6.3.1 freshening scope: HE freshens only the query result
  variable, not the input atom.
- §12.5 `union-atom` is concatenation with preserved multiplicity
  (not de-duping set union).
- §13.2 `%` uses Rust's truncated remainder, not IEEE `remainder`.
- §13.5.2 Display form of NaN is `NaN` (capital), not `nan`.
- §9.9.1 `bind!` regex is NOT anchored — name is used verbatim as
  the regex pattern.
- §C.7e / §C.7f / §C.9 DAS errors are 3-element message-prefix
  forms in HE; tracked in §E.9.2(N).

**Appendix E §E.9 extended.**
- §E.9.1 gains 17 new entries (this spec-2.2 correction set).
- §E.9.2 gains seven new HE bugs/gap entries (items M–S).

**New conformance tests (9 total).**
- T01-lexical/034-bang-prefixed-word.
- T01-lexical/035-variable-semicolon.
- T05-typing/052-atom-as-wildcard.
- T06-stdlib/113-get-type-no-type.
- T06-stdlib/114-index-atom-negative.
- T06-stdlib/115-println-string.
- T06-stdlib/116-equal-cross-type.
- T06-stdlib/117-if-empty-removed.
- T07-integration/026-add-mode-typecheck-terminate.

### spec-2.1 (2026-04-23)

Sixth-pass review against HE `3f76dc46`. Minor release: closes six
identified gaps, resolves five open concurrency design questions
(§21.14 Q1–Q5), restructures the HE-discrepancy appendix (§E.9) into
three clear subsections, and adds a new informative Appendix G
(denotational semantics) parallel to §06.

Backward-compatible for all prior sub-profile ST implementations;
MT implementations gain new optional sub-profile `MT-Snapshot` and
new type `DistributedSpace`.

**Core gap fixes.**
- §2.1.1 added — parse-tree (SyntaxNode) intermediate form; §A.11
  grammar and projection rule. Normative at Full profile; optional
  at Kernel/Core.
- §8.1c added — formal declaration of the unit atom `()` and unit
  type `(->)`; clarifies that no reserved symbol `Unit` exists.
- §11.0.1 added — underscore-prefixed stdlib helpers are reserved
  implementation-internal; B.5.1 catalogue tracks HE's current set.
- §18.4.4 rewritten — `execute_bindings` is the primary normative
  method; default projection from `execute` specified;
  bindings-merge semantics formalised.
- §05.8 promoted from informative to normative (Full profile); MT
  thread-safety clause added (§21.14 Q4).
- §C.10 rewritten to require `(: ErrorDescription Type)`. HE's
  omission tracked as §E.9.2(K) open bug.

**Concurrency resolutions (§21.14).**
- Q1: Sub-profiles declared via manifest; read-only
  `(pragma! sub-profile)` added (§9.8.1); new error
  `SubProfileManifestConflict` (§C.7h).
- Q2: `MT-Snapshot` added as optional strengthening of MT-Shared
  (§21.2, §21.4 MT-SNAPSHOT).
- Q3: `ThreadHandle` is now parametric `(-> Type Type)`; `spawn!` /
  `await!` signatures updated.
- Q4: Observer notifications fire on mutating thread synchronously
  (§5.8.2).
- Q5: `DistributedSpace` subtype of `SpaceType` with optional
  EVENTUAL-L-SPACE (§5.4.1, §21.3.1, §19.8.5).

**§E.9 restructure.**
- Split into §E.9.1 (resolved in spec, no HE action), §E.9.2 (open
  HE bugs with implementation guidance), §E.9.3 (HE is sub-profile
  ST).
- Items D, E, F, H, I, J moved to §E.9.1.
- Items A, B, C, G, K retained in §E.9.2 with new "Implementation
  guidance for HE users" paragraphs.
- §9.13 `git-module!` signature aligned with current HE (drop
  branch/tag; reserve 4-arg form as future extension).
- New error code `CircularImport` (§C.7i) for spec-required cycle
  detection.

**Appendix G (new, informative).**
- Denotational semantics parallel to §06, using the list-state
  monad with `⊥` for divergence.
- Per-op equations for all 13 kernel instructions.
- Adequacy theorem §G.5.1 with proof sketch.
- Rocq/Coq mechanisation hints (§G.6).
- CPS reformulation note (§G.7).
- Future work outlined (§G.8): concurrent schedules, powerdomain
  refinement, stronger type soundness, mechanisation.

**New conformance tests.**
- T02-parsing/041–042: parse-tree round-trip and error-position.
- T04-kernel/084–085: observer add visibility, FIFO mutation order.
- T05-typing/046–048: unit-type typing and is-function check.
- T05-typing/049–051: ErrorDescription declaration (049 is
  `he-expected-failure`).
- T06-stdlib/112: underscore-helpers-reserved convention check.
- T07-integration/025: circular-import raises CircularImport
  (`he-expected-failure`).
- T08-concurrency/111–113, 114, 122, 127, 133: concurrency Q1–Q5
  resolutions.

**Manifest schema extension.**
- §20.4 adds `expected_failures:` list (tracked known-fail tests
  that do not count against conformance).
- New legal value `MT-Snapshot` for `sub_profile:`.

**Verification tooling.**
- `verification/he-coverage.sh` allowlists underscore-prefixed
  helpers (§11.0.1).

**New glossary entries.**
- Adequacy, denotational semantics, DistributedSpace,
  ErrorDescription, ErrorType, internal helper, list-state monad,
  SpaceEvent, SpaceObserver, ObserverRef, SyntaxNode, Unit atom,
  Unit type.

### spec-2.0 (2026-04-23)

Fifth-pass review against HE `3f76dc46`. Major release: introduces
the §21 Concurrency Model and a sub-profile mechanism (ST /
MT-Shared / MT-Partitioned). Backward-compatible for ST
implementations (every spec-1.4-conforming implementation is
spec-2.0-conforming at sub-profile ST without changes). The
`MeTTa-HE-` version-prefix is dropped because the spec now defines
language-level semantics (§21 Concurrency) for which HE is one
reference implementation but not the sole authority.

**Concurrency Model (new §21).**
- Three concurrency sub-profiles slot into Kernel/Core/Full:
  - `ST` (default) — single-threaded; trivially satisfies §21.
  - `MT-Shared` — concurrent threads, per-space linearization.
  - `MT-Partitioned` — concurrent threads, one-thread-per-space.
- Per-space linearizability rule (§21.3 L-SPACE) for shared spaces.
- Linearization-point table for every space and state operation
  (§21.4).
- State-monad atomicity rules (§21.5: S-WRITE, S-RMW, S-TYPE-IMMUT).
- Evaluation concurrency rules (§21.6: E-RUNNER, E-STEP, E-FORK,
  E-SINGLE-STEP).
- Side-effect stream becomes a happens-before partial order under
  MT (§21.7 OBS-CONC).
- Bisimilarity extended to schedule-relative form (§21.8 BISIM-CONC).
- Concurrent error semantics (§21.9: ERR-CONC, ERR-ABORT).
- Module-loading rules under concurrency (§21.10: MOD-LOAD,
  MOD-SHARED-CACHE, MOD-NOT-ATOMIC).
- Optional concurrency primitives (§21.13): `spawn!`, `await!`,
  `await-barrier!`, `compare-and-swap-state!`. Conditionally
  required at sub-profile MT.
- New reserved type atom `ThreadHandle` (Appendix B.2).

**Cross-section amendments.**
- §05.12 rewritten to defer to §21.
- §10.9 amended for cross-runner error isolation (§21.9).
- §10.12 strengthened for MT-Shared multi-runner semantics (§21.6,
  §21.10).
- §14.5 extended with concurrency rules cross-ref to §21.5.
- §19.1.3 generalised: total order under ST, partial order under
  MT (§21.7).
- §19.5 schedule-relative bisimilarity clause added.
- §00.3 documents sub-profile mechanism.

**Symbol-table coverage gaps closed.**
- B.5 added bare non-deterministic wrappers `unique`, `union`,
  `intersection`, `subtraction` (defined in stdlib.metta:624-663,
  documented in §12.11, previously missing from B.5/B.8).
- B.5 added internal helpers `switch-internal`, `switch-minimal`,
  `_minimal-foldl-atom`,
  `_collapse-add-next-atom-from-collapse-bind-result` with internal-
  helper annotation.
- B.6 added json-module helpers `dict-space`, `get-keys`,
  `get-value` (documented in §17.3).
- B.6 added DAS op `das-service-status!` (§17.4).
- B.8 alphabetical index synchronized with B.5/B.6/B.2 additions.
- §15.6.1 extended with wrapper-type reference for the Doc*
  family of documentation DSL atoms.

**New conformance tests.**
- T06-stdlib/108–111: bare `unique`, `union`, `intersection`,
  `subtraction` (non-deterministic wrappers from §12.11).
- T07-integration/019–024: smoke tests for builtin modules
  json (encode-roundtrip, dict-space-keys), fileio (write-read),
  random (seeded determinism), das (import), catalog (list-all).
- T08-concurrency: NEW test directory seeded with 8 representative
  tests across 8 categories (linearizability, state atomicity,
  conjunctive interleaving, multi-runner, spawn-await, CAS,
  barrier, module cache). Required only at sub-profile MT.

**New verification tooling.**
- `verification/he-coverage.sh`: enumerates symbols registered in
  HE source and reports those NOT appearing in Appendix B.
  Informational; does not fail verification. Wired into
  `verify-all.sh`. Surfaces symbols that drift between HE and the
  spec (closes the regression class that hid prior B.5/B.6 gaps).

**Cross-reference fix.**
- §08.7.6 reference to `§07.9.1` corrected to `§07.4.1` (the
  actual location of "Error-preferring resolution").

**Glossary additions.**
- Happens-before, Linearization point, Linearizability, Sub-profile,
  Thread, ThreadHandle (Appendix F).

### spec-1.4 (2026-04-23)

Fourth-pass review against HE `3f76dc46`. Patch-level release:
accuracy fixes and reference-pointer corrections only. No normative
behaviour changes, no new rules, no new conformance tests.

**Correctness fixes.**
- §06.0 and §06.18 kernel instruction count reworded to "12 embedded
  kernel instructions plus the auxiliary `return` form (13 named
  kernel symbols in total)". Resolves the apparent inconsistency
  between the prior "13 instructions" phrasing (which counted
  `return` among them) and the §6.3.6 embedded-op enumeration
  (which correctly excludes `return`). HE's kernel defines exactly
  13 symbols (`lib/src/metta/mod.rs:35-48`); the reworded phrasing
  exposes that structure explicitly.
- §08.1b and §E.9 source reference for `ErrorDescription` corrected.
  The prior pointer `stdlib.metta:11` pointed to a blank line;
  actual usages are at lines 21, 30, 32. Promoted to a known
  HE-level bug (§E.9 item K): `ErrorDescription` is used as a
  return-type codomain but never has a `(: ErrorDescription Type)`
  declaration in HE 0.2.10. Preferred upstream fix documented.

**Documentation drift.**
- README conformance-test counts refreshed to actual values
  (T01=33, T02=40, T03=62, T04=83, T05=45, T06=107, T07=18;
  previously "~30 / ~40 / ~60 / ~80 / ~40 / ~100 / ~15").
- Spec version pinned to `MeTTa-HE-0.2.10-spec-1.4`.

### spec-1.3 (2026-04-23)

Third-pass review against HE `3f76dc46`. Additive only; no breaking
changes. Summary:

**Correctness fixes.**
- §11.0 `cons-atom` return type corrected from
  `(-> Atom Expression Expression)` to `(-> Atom Expression Atom)`;
  aligns with kernel §06.8 and HE implementation. Added footnote
  explaining the rationale.
- §08.3.1 `is_func` predicate now explicitly requires at least 2
  children (arrow symbol + return type); the degenerate form `(->)`
  is specified as the unit type, not an arrow type.

**Algorithmic specifications added.**
- §04.1.1 Custom-matcher protocol promoted to a normative subsection
  with explicit `custom_match` signature and dispatch rule.
- §04.2.2 (I2) invariant clarified: merging uses structural equality
  on resolved values, not matching.
- §04.5.3 BindingsSet multi-set contract (multiplicity preservation,
  permitted/prohibited deduplication, unobservable order).
- §04.6.1/§04.6.2 `has_loops` normative pseudocode and conforming
  alternatives.
- §04.7.1/§04.7.2 `narrow_vars` normative pseudocode and properties.
- §06.2.1 Special control atoms (Empty, NotReducible, (), Error) as
  data values — meta-type table, position-specific behaviour table,
  observability guarantees.
- §06.3.3 Frame depth precisely defined; stack-overflow check timing
  documented; pragma-change-during-evaluation semantics.
- §06.6.6 Propagation of control atoms through `chain`.
- §08.5.0 `match_types` algorithm (replace-then-match with grounded
  wildcard); Atom NOT replaced.
- §08.7.2 Type-variable freshness contract (shared-ID preservation,
  idempotence).
- §08.7.6 Multi-alternative type synthesis (combination enumeration,
  error-preferring resolution).
- §08.4 SUB-ARROW conformance disposition strengthened:
  Kernel/Core-optional, Full-required.

**Normative gaps filled.**
- §01.4.2 Unknown-escape disposition normative (strict-reject OR
  preserve-literally modes; both conforming).
- §01.4.3 Bare `$` sigil normative (legal, empty-name variable).
- §01.6.5 Numeric literal grammar explicit (int/float/scientific);
  `Inf`, `NaN`, hex/octal/binary NOT accepted as source.
- §01.6.1 Reverse-order lookup rewritten; §01.6.3a tokenizer
  ambiguity tie-breaking added.
- §01.7.1 Parse error recovery (stop-on-first-error vs best-effort
  recovery, both conforming).
- §02.3.1 `!` directive layering: not lexer-level; parser/runner
  policy.
- §03.3 Variable ID contract formalised; `make_variables_unique`
  normative algorithm; shared-ID preservation algorithm pseudocode.
- §03.6 Grounded interface extended with Display, serialize;
  forward reference to §18.
- §09.2.1a Module name-resolution examples; §09.2.1b cycle detection.
- §10.4.1 Runner-level `!` recognition clarified.
- §13.5.1/§13.5.2 NaN/Inf arithmetic and comparison tables.
- §18.4.5 Display contract (round-trippability, non-round-trippable
  sentinel form, formatting constraints).
- §18.6 Cross-host-type equality normative (serializer-based fallback).

**Error taxonomy extended.**
- §C.1.1 Decision rule for 3-element vs 4-element error shape; code
  atoms MUST be symbols.
- §C.7e `ServiceNotAvailable` dedicated subsection.
- §C.7f `ServiceNotRegistered` dedicated subsection.
- §C.7g Integer overflow disposition normative (silent wrap, no
  Error atom).

**Glossary entries added.** `CachingMapper`, `Custom matcher`,
`Frame depth`, `Inf`, `NaN`, `Serializer bridge`.

**New conformance tests.**
- T01-lexical/032 Unknown-escape disposition (accepts either mode).
- T01-lexical/033 Bare `$` sigil.
- T03-matching/061 Custom-matcher asymmetry via type-match.
- T03-matching/062 BindingsSet multi-set multiplicity preservation.
- T04-kernel/082 Empty as data (in space, matched, observed).
- T04-kernel/083 NotReducible propagation through chain.
- T05-typing/044 `%Undefined%` as type-match wildcard.
- T05-typing/045 SUB-ARROW contravariant subtyping (Full-profile).
- T06-stdlib/106 Integer overflow wrapping.
- T06-stdlib/107 NaN comparison table.
- T07-integration/018 `interpreter bare-minimal` pragma scope.

### spec-1.2 (2026-04-23)

Second-pass gap review against HE `3f76dc46`. Additive only; no
breaking changes. Summary:

**Missing user-facing ops added.**
- §12.9a `first-from-pair` — extracts first element of a 2-element
  pair, error on malformed input.
- §12.10 `match-types` — type-unification predicate with
  `%Undefined%` / `Atom` wildcards; returns then/else branch.
- §12.10 `match-type-or` — fold step combining a Boolean accumulator
  with `match-types` result, used in `check_if_function_type_is_applicable`.

**Error-code subsections added to Appendix C.**
- §C.7a `DivisionByZero` — integer `/` and `%` with zero divisor.
- §C.7b `UnsignedIntegerIsExpected` — `pow-math` oversize exponent
  and `pragma! max-stack-depth` with negative value.
- §C.7c `RangeIsEmpty` — RNG ops with `start ≥ end`.
- §C.7d `IncorrectArgument` — unified subsection distinguishing the
  `ExecError` variant (→ `NotReducible`) from the error-code atom.

**Appendix B coverage extended.**
- B.5 summary tables: added `add-reduct`, `add-atoms`, `new-state`,
  `module-space-no-deps`, `first-from-pair`, `match-types`,
  `match-type-or`, `assert`, `assertIncludes`, and the six remaining
  `assert{Alpha,}{Equal{ToResult,},}{Msg,}` variants; added
  `@doc-formal`, `@item`, `help!`, `help-internal!`, `help-space!`,
  `help-param!`, `get-doc-function`, `get-doc-atom`, `get-doc-params`,
  `undefined-doc-function-type`, `for-each-in-atom`, `noreduce-eq`.
- B.8 alphabetical index: every symbol added in B.5 plus cross-links
  to new error codes (`DivisionByZero`, `UnsignedIntegerIsExpected`,
  `RangeIsEmpty`, `IncorrectArgument`), plus `StateMonad` and
  `if-equal`.
- B.8 pointer fixes: `mod-space!` §10.8 → §9.14; `print-mods!` §10.8
  → §9.15; `register-module!` §10.8 → §9.12; `git-module!` §10.8 →
  §9.13; `import!` §10.5 → §9.6; `include` §10.5 → §9.7; `pragma!`
  §10.6 → §9.8; `get-doc` §15.6 → §15.7; `get-doc-single-atom` §15.6
  → §15.7.

### spec-1.1 (2026-04-23)

Comprehensive gap review against HE `3f76dc46`. No breaking changes.
Summary:

**Correctness fixes.**
- §15 `trace!`, `println!`, `print-alternatives!` signatures corrected
  to match HE (`%Undefined%` and meta-type `Atom` marker positions).
- §09.12 `register-module!` corrected: single-path argument (was 4).
- §09.13 `git-module!` corrected: single-URL argument.
- §09.6.1a import symbol `&` normalisation rule added.
- §09.8 pragma table corrected: removed non-existent
  `interpreter-error`; added `type-check auto` and
  `interpreter bare-minimal`; documented `max-stack-depth` error case.
- §08.4 SUB-ATOM restated as meta-type check (SUB-ATOM-META); prior
  TMATCH-ATOM wildcard rules removed (HE does not implement them).
- §10.12 multiple-runner sharing (Environment) documented.
- §10.9 parse-error `TERMINATE` path clarified; speculative "continue"
  mode removed.
- §17.1 `reset-random-generator` vs `set-random-seed` unit-type
  inconsistency documented.
- §17.2 `file-open!` mode combination rule (c requires w), `file-write!`
  panic quirk, `file-seek!` error-swallowing documented.
- §18.4.1 empty-result mapping (Ok([]) → [(Empty, θ)]) documented.
- §18.6.1 `Number` cross-variant equality promotion documented.
- §C.9 error-atom table expanded with stdlib/module/builtin-module
  patterns.

**Missing features added.**
- §11.0 Kernel ops exposed in stdlib (eval, evalc, chain, unify,
  function, return, cons-atom, decons-atom, context-space, metta,
  collapse-bind, superpose-bind).
- §11.12 `pragma!` operation full per-op template.
- §14.5 State-monad family (`new-state`, `change-state!`, `get-state`,
  `_new-state`) with full signatures; `StateMonad` type.
- §14.5 `add-reduct` and `add-atoms` entries.
- §15.6 Documentation constructor table (`@doc`, `@doc-formal`,
  `@param`, `@params`, `@return`, `@desc`, `@item`, `@type`, `@kind`).
- §08.1a `Type` kind.
- §08.1b Reserved type-atom table (16 types).
- §08.14.1 `type-check auto` pragma semantics.
- §08.14.2 Bottom-type status (Empty is result-level only).
- §09.2.1 Module name grammar with `:` separator.
- §09.2.2 ModId reserved values.
- §09.4.1 `ModuleLoader` trait and §9.4.2 `ResourceKey` enum.
- §09.10.1 `corelib` / `stdlib` duality.
- §09.10.2 Catalog search paths.
- §09.10.3 Module file formats.
- §09.11 `PkgInfo` and dependency resolution.
- §09.5.1 `module-space-no-deps`.
- §10.14.1 `EXEC_SYMBOL` / ADD→INTERPRET state machine.
- §10.14.2 `init.metta` initialisation hook.
- §17.3 JSON module helpers (`get-value`, `get-keys`, `dict-space`).
- §17.4 DAS operations table including `das-service-status!`, error
  atoms, feature gate.
- §17.5 Catalog operation arguments (`"all"` / `"specified-mods"`).
- §17.6 `skel` module disposition.
- §17.7 REPL configuration tokens (informative).
- §17.8 Profile / feature-gate table updated.
- §18.1 `Grounded`/`GroundedAtom` full trait surface.
- §18.5 Serializer four-primitive protocol; `ConvertingSerializer`,
  `NullSerializer`, Hasher bridge.
- §18.12 DynSpace contract (pointer equality, match_, C/Python
  construction).
- §18.13 C FFI (hyperonc) contract.
- §18.14 Python FFI (`OperationAtom`, `MatchableObject`, Kwargs, error
  mapping).

**Clarifications (non-normative or minor tightening).**
- §03.3 Variable ID counter, `CachingMapper` ID-sharing,
  `parse_name` rules.
- §03.13 Atom constructors (`Atom::sym`, `Atom::var`, `Atom::expr`,
  `Atom::gnd`, `Atom::value`).
- §04.1.1 Custom-matcher asymmetry promoted to overview.
- §06.13 `metta_call` CPS split note.
- §07.3 Absent-type case (empty-types → empty-results, not error).
- §07.8 `metta_call` dispatches via kernel `(eval …)`.
- §07.12 Evaluation-order table corrected; grounded ops do not choose.
- §09.7.1 `include` returns last-directive result only.
- §B.2 Reserved type-atom table expanded to match §8.1b.
- §F Glossary additions: kind, Kwargs, ModId, ModuleLoader,
  ModuleSpace, PkgInfo, ResourceKey, StateMonad, Stdlib/Corelib,
  EXEC_SYMBOL.
- §E.9 Known discrepancies refreshed.

**New conformance tests.**
- T01-lexical/031 `#` in variable name (reject).
- T04-kernel/101 `!` directive dispatch.
- T05-typing/041 `get-type` ill-typed → `()`.
- T05-typing/042 `Type` as kind.
- T05-typing/043 `type-check auto` pragma.
- T06-stdlib/101 pragma `max-stack-depth`.
- T06-stdlib/102 pragma negative depth → Error.
- T06-stdlib/103 `add-atoms` expression.
- T06-stdlib/104 state-monad round-trip.
- T06-stdlib/105 `pow-math` integer exponent overflow.
- T07-integration/016 pragma `interpreter bare-minimal`.
- T07-integration/017 `register-module!` 1-arg contract.

### spec-1.0

Initial draft of the MeTTa language specification.

This is an exhaustive formal specification of the MeTTa programming language
as implemented by the hyperon-experimental reference implementation ("MeTTa HE").
The goal of this document is three-fold:

1. **Precision.** Every observable behaviour of the reference implementation is
   given a formal semantic rule so that another implementation can be verified
   **bisimilar** to MeTTa HE from this spec alone.
2. **Exhaustiveness.** Every built-in function, control structure, type-system
   construct, syntactic form, and evaluation rule is catalogued.
3. **Mechanisation-readiness.** Sections 06 (kernel small-step SOS) and 08 (type
   judgments) are written so their inference rules transcribe directly to
   Rocq/Coq `Inductive` definitions. Spec-only display notation is marked
   explicitly.

## How to Read This Spec

Three reading paths are supported:

### For language theorists
1. `spec/00-preamble.md` → notation, conformance classes.
2. `spec/02-syntax.md`, `spec/03-atoms.md` → abstract syntax.
3. `spec/04-matching.md` → unification as a relation.
4. `spec/06-kernel-semantics.md` → small-step SOS.
5. `spec/08-type-system.md` → bidirectional judgments.
6. `spec/19-bisimilarity.md` → observational equivalence.
7. `spec/D-metamathematics.md` → soundness, determinism-mod-permutation, Turing-completeness.

### For bisimilarity-checker implementors
1. `spec/00-preamble.md`
2. `spec/06-kernel-semantics.md` → the 13 kernel transitions you must mirror.
3. `spec/19-bisimilarity.md` → proof-obligation template.
4. `spec/20-conformance.md` → test-suite harness contract.
5. `spec/C-errors.md` → error atoms to expect.

### For MeTTa-implementation engineers
1. `spec/00-preamble.md`
2. `spec/01-lexical.md`, `spec/02-syntax.md`, `spec/03-atoms.md` → parser and data model.
3. `spec/05-spaces.md` → atomspace ADT.
4. `spec/07-interpreter.md` → top-level evaluation algorithm.
5. `spec/10-runner.md` → directives and text ingestion.
6. `spec/11-stdlib-core.md` through `spec/16-stdlib-strings.md` → standard library.
7. `spec/17-builtin-modules.md`, `spec/18-grounded-ffi.md` → extension API.
8. `spec/20-conformance.md` → how to prove your implementation conforms.
9. `spec/E-source-map.md` → informative pointers back to HE source.

## Layout

```
metta-specification/
├── README.md                          — this file
├── spec/
│   ├── 00-preamble.md                 — scope, normative/informative, notation
│   ├── 01-lexical.md                  — characters, tokens, parser
│   ├── 02-syntax.md                   — concrete + abstract syntax
│   ├── 03-atoms.md                    — the atom algebra (Symbol/Variable/Expression/Grounded)
│   ├── 04-matching.md                 — unification, Bindings, BindingsSet
│   ├── 05-spaces.md                   — atomspace ADT and operations
│   ├── 06-kernel-semantics.md         — small-step SOS for the 13 kernel ops ★
│   ├── 07-interpreter.md              — metta() top-level evaluation
│   ├── 08-type-system.md              — bidirectional judgments, meta-types
│   ├── 09-modules.md                  — module system and imports
│   ├── 10-runner.md                   — top-level directives, text ingestion
│   ├── 11-stdlib-core.md              — control flow, quoting, sealing
│   ├── 12-stdlib-atoms.md             — atom manipulation (cons/decons/car/cdr/...)
│   ├── 13-stdlib-arithmetic.md        — arithmetic and math library
│   ├── 14-stdlib-space.md             — space operations
│   ├── 15-stdlib-debug.md             — trace/println/assert/@doc/get-doc
│   ├── 16-stdlib-strings.md           — string operations
│   ├── 17-builtin-modules.md          — random / fileio / json / das / catalog
│   ├── 18-grounded-ffi.md             — foreign-atom contract
│   ├── 19-bisimilarity.md             — observational equivalence ★
│   ├── 20-conformance.md              — test-suite format, profiles
│   ├── 21-concurrency.md              — concurrency model and sub-profiles ★
│   ├── A-bnf-grammar.md               — complete EBNF
│   ├── B-reserved-symbols.md          — exhaustive tables of symbols
│   ├── C-errors.md                    — error atom taxonomy
│   ├── D-metamathematics.md           — properties and proofs
│   ├── E-source-map.md                — informative HE cross-reference
│   └── F-glossary.md                  — terminology
├── conformance/
│   ├── README.md                      — harness, expected-output format
│   ├── T01-lexical/                   — 35 tests
│   ├── T02-parsing/                   — 40 tests
│   ├── T03-matching/                  — 62 tests
│   ├── T04-kernel/                    — 83 tests
│   ├── T05-typing/                    — 46 tests
│   ├── T06-stdlib/                    — 116 tests
│   ├── T07-integration/               — 25 tests
│   └── T08-concurrency/               — 8 seed tests (sub-profile MT only)
└── verification/
    ├── README.md                      — verification harness overview
    ├── xref-check.sh                  — §-reference resolution
    ├── symbol-coverage.sh             — Appendix B → spec coverage
    ├── he-coverage.sh                 — HE → Appendix B coverage (informational)
    └── verify-all.sh                  — runs every check
```

## Conformance Profiles

| Profile    | Required sections             | Required conformance tests                                              |
|------------|-------------------------------|-------------------------------------------------------------------------|
| **Kernel** | §01–§10, Appendix A, B, C     | T01–T04                                                                 |
| **Core**   | + §11–§16                     | + T05, T06                                                              |
| **Full**   | + §17, §18, §19, §20          | + T07, and all builtin-module tests with applicable platform exemptions |

Orthogonal **concurrency sub-profile** (§21.2):

| Sub-profile        | Threads | Spaces                  | T08 required? |
|--------------------|---------|-------------------------|---------------|
| **ST** (default)   | 1       | Single-owner            | No (skipped)  |
| **MT-Shared**      | ≥ 2     | Shared, linearized      | Yes           |
| **MT-Partitioned** | ≥ 2     | One-thread-per-space    | Yes (MT subset) |

An implementation declares its profile. The conformance test suite enforces it.

## Versioning

- **Spec version** is independent of MeTTa HE version. This document is
  pinned to HE commit `3f76dc46` (MeTTa-HE-0.2.10).
- **Breaking changes** to the spec bump the major number (e.g. `spec-2.0`).
- **Additive changes** (new stdlib op specs, new tests) bump the minor number.
- **Clarifications** that do not change normative meaning bump the patch number.

## Non-Normative vs Normative

Every paragraph in the spec is labelled:

- **[N] Normative** — conforming implementations must satisfy this.
- **[I] Informative** — provided for understanding, not binding.

Sources of informative content include: Appendix E (source cross-reference),
Appendix D proofs (the proofs are informative; the *properties they prove* are
normative statements about the semantics), DAS/catalog modules, and any text
marked as "rationale", "commentary", or "example".

## License

The specification text is licensed under CC-BY-4.0. The conformance test suite
is licensed under MIT.

## Acknowledgements

This specification distills and formalises material from:

- Meredith, Goertzel, Warrell, Vandervorst. *Meta-MeTTa: an operational
  semantics for MeTTa.* (MOPS)
- The hyperon-experimental `docs/metta.md` and `docs/minimal-metta.md` prose
  documents.
- The MeTTa HE Rust source tree (see Appendix E for section-by-section
  citations).

The novel contributions of this document are:
- Fully formal small-step SOS covering every kernel instruction
  (§06 supersedes the pseudocode in `docs/minimal-metta.md`).
- Bidirectional typing judgments (§08 supersedes the Python-like pseudocode
  in `docs/metta.md`).
- Explicit observational-equivalence relation suitable for bisimilarity
  verification (§19; not previously formalised).
- Exhaustive stdlib catalogue with per-op semantic rules (§11–§16).
- Mechanisation-ready notation throughout (supports direct Rocq transcription).
