# 04 — Chapter Map of §01–§21

This file gives a one-paragraph-to-half-page summary of each
numbered chapter in the spec. The intent is to let you decide,
before opening a chapter, what it covers, what you must know to
read it, and whether your role needs it. The summaries are
**informative**; the spec itself is the normative source.

The conventions referenced below — Unicode notation,
inference-rule format, judgment shapes, `★` density marker —
are all defined in [`03-spec-conventions.md`](03-spec-conventions.md).
Read that file first if you have not.

Each chapter entry lists:

- **What it specifies** — the chapter's central content.
- **Key rules / judgments** — the named inference rules and
  judgment shapes introduced.
- **Depends on** — earlier chapters that are prerequisite.
- **Audience** — which of theorist (T) / implementer (I) /
  conformance-checker (C) needs it.

A summary table follows at §4.22.

---

## §01 Lexical [`spec/01-lexical.md`]

**What it specifies.** The character set (UTF-8), token
classes (parentheses, strings, words, numerals, variables),
whitespace, comments (`;` to end of line), and string escape
sequences. The chapter fixes the *concrete* surface syntax at
the character-stream level.

**Key rules / judgments.** Tokeniser dispatch rules; comment
adjacency rules (whether a comment can sit between two tokens);
unknown-escape disposition (informative — implementations may
warn or ignore).

**Depends on.** `spec/00-preamble.md`.

**Audience.** I (always); T (only for §1.7 error reporting if
formalising parsers).

---

## §02 Syntax [`spec/02-syntax.md`]

**What it specifies.** Concrete and abstract syntax for
MeTTa. Programs are sequences of top-level *directives*:
either an `add-atom` directive (a bare atom, becomes part of
the program's space) or an *eval* directive (`!`-prefixed,
evaluates its operand). The chapter fixes the parse-tree
structure, distinguishes top-level versus nested atoms, and
defines well-formedness.

**Key rules / judgments.** Two-phase parsing (tokens → parse
tree → atoms); `!` directive marker; type declarations
(`:` declarations) and equation declarations (`=` rules) at
the top level.

**Depends on.** §01 (tokens).

**Audience.** I (always); T (only if formalising parsers); C
(rarely).

---

## §03 Atoms [`spec/03-atoms.md`]

**What it specifies.** The four kinds of MeTTa atom (Symbol,
Variable, Expression, Grounded), the unit atom `()`,
meta-type classification (which atoms are which kind),
structural equality `eq` on atoms, variable IDs (the
fresh-variable protocol), and α-equivalence `≡α`.

**Key rules / judgments.** Atom-kind classification (the
`MT(a)` function returning `Symbol | Variable | Expression |
Grounded`); structural equality `eq` on atoms (decidable);
α-equivalence `a ≡α b` defined as Leibniz equality on
canonicalised atoms.

**Depends on.** §02 (atom syntax).

**Audience.** All. This chapter is short but every later
chapter assumes its definitions (especially the four atom
kinds and α-equivalence).

---

## §04 Matching, Bindings, and Unification ★ [`spec/04-matching.md`]

**What it specifies.** The single densest chapter in the
spec. It defines:

- The matching judgment `a ≈ b ⊣ θ`.
- The Bindings structure (substitutions plus union-find
  equalities on variables).
- The bindings merge `⊕` (multiset-valued).
- The BindingsSet, used to capture multi-valued matching from
  custom matchers.
- Loop detection (`has_loops`) for cyclic substitutions.
- Variable narrowing (`narrow_vars θ V ⇒ θ'`).

**Key rules / judgments.** `a ≈ b ⊣ θ`, `a ≡α b`,
`θ₁ ⊕ θ₂ ⇒ Θ`, `θ ∈ θ₁ ⊕ θ₂`. Named rules:
`M-SYM-SYM-EQ`, `M-SYM-SYM-NEQ` `[failure]`, `M-VAR-VAR-SAME`,
`M-VAR-VAR-DISTINCT`, `M-VAR-ATOM`, `M-ATOM-VAR`,
`M-EXPR-EXPR`, `M-EXPR-EXPR-LEN-DIFF` `[failure]`,
`M-GND-DEFAULT`, `M-GND-CUSTOM-LEFT`, `M-GND-CUSTOM-RIGHT`,
`M-KIND-MISMATCH` `[failure]`. The chapter's §4.3.2 has a
16-pair coverage table proving exhaustiveness.

**Depends on.** §03 (atom kinds).

**Audience.** All. T for the formal definitions; I for the
matcher implementation; C for understanding why two atoms are
considered equivalent in test comparison.

**Time budget.** 2–3 hours for a first read.

---

## §05 Spaces [`spec/05-spaces.md`]

**What it specifies.** The *atomspace*: a queryable container
of atoms. Defines abstract signature (insert, remove, query,
replace), query semantics, the Space type, dynamic spaces
(`DynSpace`), GroundingSpace (the canonical reference impl),
the observer pattern (Full profile), and ordering /
linearizability of mutations.

**Key rules / judgments.** Query semantics: `match` returns a
BindingsSet. Space mutations are conceptually atomic; for
multi-threaded sub-profiles, §05.6 fixes the linearization
order.

**Depends on.** §04 (matching).

**Audience.** All.

---

## §06 Kernel Semantics ★ [`spec/06-kernel-semantics.md`]

**What it specifies.** The small-step operational semantics
of the MeTTa kernel. Defines:

- The kernel configuration `C ≡ ⟨P, F, Σ⟩`.
- The step relation `C → C'` and its closure `⇒*`.
- Reductions for the 13 kernel instructions: `eval`, `evalc`,
  `chain`, `unify`, `cons-atom`, `decons-atom`, `function`,
  `return`, `collapse-bind`, `superpose-bind`, `metta`,
  `context-space`, `call-native`.

**Key rules / judgments.** `C → C'`, `C ⇒* F`. Named rules
include `Step_Eval_Match`, `Step_Eval_Empty`, `Step_Chain_Cont`,
`Step_Unify_Match`, `Step_Cons_Atom`, `Step_Function_Body`,
`Step_Return_Body`, `Step_Superpose`, ~25 rules total.

**Depends on.** §03 (atoms), §04 (matching), §05 (spaces).

**Audience.** All. ★ density: budget 4–6 hours.

---

## §07 Top-level Interpreter ★ [`spec/07-interpreter.md`]

**What it specifies.** The `metta()` function, which is the
public entry point of the interpreter. It handles type-driven
dispatch, applicative-order argument evaluation, and the
bridge into kernel reductions. Defines the top-level
configuration (5-tuple) and ~28 SOS rules covering
`metta`-call, `type_cast`, `interpret_expression`,
`interpret_function`, `interpret_args`, `interpret_tuple`.

**Key rules / judgments.** `top_config → top_config'`. Named
rule prefixes: `M-METTA-*`, `M-CAST-*`, `M-EXPR-*`,
`M-FUNC-*`, `M-CALL-*`, `M-CHECK-*`. The chapter ends with
§7.5 *tuple-first dispatch*, fixed in spec-3.0.4 to align with
HE.

**Depends on.** §06 (kernel SOS), §08 (type system).

**Audience.** All. ★ density: budget 3–5 hours.

---

## §08 Type System [`spec/08-type-system.md`]

**What it specifies.** A bidirectional type system for atoms.
Types are themselves atoms (with `Type` as the kind of types).
Provides synthesis `Σ ⊢ a ⇒ T`, checking `Σ ⊢ a ⇐ T`, the
subtype relation `<:`, the type-matching judgment, the
function-type (arrow) constructor, and the disable-typechecking
type `%Undefined%`.

**Key rules / judgments.** `Σ ⊢ a ⇒ T`, `Σ ⊢ a ⇐ T`,
`Σ ⊢ T₁ <: T₂`, `Σ ⊢ T₁ ≈ᵀ T₂ ⊣ θ`. Treatment of
`%Undefined%` as the universal type that disables type
errors.

**Depends on.** §03 (atoms), §04 (matching), §05 (spaces).

**Audience.** All. T for soundness and progress reasoning; I
for the synthesise / check algorithm; C for understanding type
errors.

---

## §09 Modules [`spec/09-modules.md`]

**What it specifies.** Module identity (a path of `:`-separated
segments), the module tree (parent-child relationships), the
abstract `MettaMod` record, ModuleSpace (informative), the
`import!` and `include` directives, and the per-module
`pragma!` mechanism.

**Key rules / judgments.** Pragma-resolution rule (per-module
with parent-fallback, fixed in spec-3.0). Circular-import
detection (spec-normative, HE bug §E.9.G).

**Depends on.** §05 (spaces), §10 (runner).

**Audience.** I primarily. C for understanding module-scoped
test contexts.

---

## §10 Runner [`spec/10-runner.md`]

**What it specifies.** The top-level event loop that ingests
program text, parses directives, and dispatches them to either
`add-atom` or `eval`. Maintains the runner state (current
module, module tree, pragma settings, input stream, result
accumulator).

**Key rules / judgments.** Directive-dispatch rules: when to
`add-atom`, when to `eval`. Top-level `import!`, `pragma!`,
`bind!` semantics.

**Depends on.** §07 (interpreter), §09 (modules).

**Audience.** I.

---

## §11 Stdlib Core [`spec/11-stdlib-core.md`]

**What it specifies.** Control-flow operations: `=`, `if`,
pattern-match operators (`let`, `let*`, `switch`, `case`),
booleans, quoting (`quote`, `unquote`, `sealed`), and
equality `==`. The chapter follows the per-op template defined
in `spec/00-preamble.md §0.11`.

**Key rules / judgments.** Each operation has its own
*Semantics rule(s)* field; for MeTTa-defined operations, the
spec quotes the relevant `stdlib.metta` snippet (Appendix H).

**Depends on.** §06 (kernel), §07 (top-level), §08 (types),
Appendix H (stdlib.metta).

**Audience.** I.

---

## §12 Stdlib Atoms [`spec/12-stdlib-atoms.md`]

**What it specifies.** Atom-manipulation operations:
`car-atom`, `cdr-atom`, `cons-atom`, `decons-atom`,
`size-atom`, `index-atom`, set-like operations
(`unique-atom`, `union-atom`, `intersection-atom`,
`subtraction-atom`), higher-order ops (`map-atom`,
`filter-atom`, `foldl-atom`), and aggregate ops
(`min-atom`, `max-atom`).

**Depends on.** §06, §11, Appendix H.

**Audience.** I.

---

## §13 Stdlib Arithmetic [`spec/13-stdlib-arithmetic.md`]

**What it specifies.** The `Number` type (Integer ∪ Float as
runtime tag), binary arithmetic (`+`, `-`, `*`, `/`, `%`),
comparison (`<`, `>`, `<=`, `>=`), boolean logic (`and`, `or`,
`not`, `xor`), math library (`pow-math`, `abs`, `min`, `max`),
numeric equality semantics, and Float ULP comparison rules.

**Notable detail.** In spec-3.0.4, the `pow-math` operation
returns `Float` universally regardless of input type, matching
HE's `f64`-based implementation.

**Depends on.** §06, §08, §11.

**Audience.** I.

---

## §14 Stdlib Space [`spec/14-stdlib-space.md`]

**What it specifies.** Space operations as MeTTa-callable
stdlib: `new-space`, `add-atom`, `remove-atom`, `match`,
`get-atoms`, `add-reduct`, `add-reducts`, `add-atoms`. Defines
`&self` (the active space token) and conjunctive query
semantics (multi-pattern queries).

**Depends on.** §05 (atomspace abstract signature), §06,
§11, §21 (sub-profile MT-Snapshot for conjunctive atomicity).

**Audience.** I.

---

## §15 Stdlib Debug [`spec/15-stdlib-debug.md`]

**What it specifies.** Debugging operations: `trace!`,
`println!`, `print-alternatives!`, `=alpha` (α-equivalence
predicate), assertions (`assert-equal`, `assert-equal-to-result`,
`assert-alpha-equal`), documentation metadata (`@doc` and
related), documentation retrieval (`get-doc`).

**Depends on.** §03 (α-equivalence), §06, §11.

**Audience.** I.

---

## §16 Stdlib Strings [`spec/16-stdlib-strings.md`]

**What it specifies.** String type, `format-args` (printf-style
formatting), `sort-strings`. Brief chapter; most string
manipulation is performed via grounded host functions.

**Depends on.** §06, §08.

**Audience.** I.

---

## §17 Builtin Modules [`spec/17-builtin-modules.md`]

**What it specifies.** Optional / feature-gated modules:
`random` (RNG), `fileio` (file I/O), `json`
(encode/decode), `das` (Distributed Atomspace), `catalog`
(module registry). Plus informative `skel` (developer
scaffold) and REPL configuration tokens.

**Notable detail.** `das` requires sub-profile MT-Shared or
stronger to give non-trivial `das-barrier!` semantics; ST
implementations satisfy `das` trivially or omit it.

**Depends on.** §05, §11–§16, §21 (for DAS sub-profile
interaction).

**Audience.** I (for relevant feature gates); C (for
declaring feature support).

---

## §18 Grounded FFI [`spec/18-grounded-ffi.md`]

**What it specifies.** The contract that **grounded atoms**
(host-side native values like Rust integers, file handles, or
custom domain objects) must satisfy. Five contract methods:
type declaration, matching, execution, serialization
(optional), and equality. The chapter ends with the **5 FFI
axioms** that the Rocq mechanization treats as host-provided
parameters: `eq_gnd_refl`, `eq_gnd_sym`, `eq_gnd_trans`,
`eq_gnd_congruent`, `gv_match_eq_compat`.

**Depends on.** §03 (atoms, esp. grounded), §04 (matching),
§08 (types).

**Audience.** I (for FFI implementation); T (for the
algebraic content of the 5 axioms).

---

## §19 Bisimilarity ★ [`spec/19-bisimilarity.md`]

**What it specifies.** The **conformance criterion**: when
two implementations are observationally equivalent (`≈_obs`).
Defines what is observable (result multisets modulo
α-equivalence, error multisets, stdout, stderr, termination)
and what is not (timing, internal IDs, performance), the
α-equivalence rule for observations, and the four-part
proof-obligation template R.1–R.4 (initial agreement, step
matching, observation compatibility, termination
preservation).

**Key rules / judgments.** `r₁ ≈_obs r₂`. The R.1–R.4
template is given formally; see `../verification/04-r1-r4-framework.md`
for an even fuller treatment.

**Depends on.** §06 (kernel), §07 (top-level), §03
(α-equivalence).

**Audience.** All. C primarily; T for formal proofs; I for
understanding what counts as a conformance failure.

---

## §20 Conformance [`spec/20-conformance.md`]

**What it specifies.** The conformance test framework:
suites (T01–T08), test structure (`.metta` source +
`.expected.yaml` metadata), the harness contract, profile
declaration mechanism, reporting format, exemptions
(platform-dependent, RNG, FP), and multiple-implementation
testing (vendor baseline reports).

**Key rules / judgments.** No new judgments; the chapter
operationalises §19 into a finite testable corpus.

**Depends on.** §19 (the criterion that tests sample).

**Audience.** I and C primarily; T as informational.

---

## §21 Concurrency [`spec/21-concurrency.md`]

**What it specifies.** Concurrency sub-profiles (ST,
MT-Shared, MT-Snapshot, MT-Partitioned), per-space
linearizability, linearization-point assignments per
operation, state-monad atomicity, evaluation concurrency,
side-effect stream under concurrency, observability
extension, primitives (spawn / await / barrier),
distributed-atomspace replication semantics, deadlock-freedom
guarantees.

**Key rules / judgments.** `L-SPACE-OP` rule for
linearization; `MT-SNAPSHOT` rule for conjunctive-query
atomicity; happens-before partial order definitions.

**Depends on.** All earlier chapters; depth depends heavily
on declared sub-profile.

**Audience.** I (for MT sub-profiles); C (for declaring sub-
profile).

**Time budget.** ST implementations: read §21.2 (one page)
and stop. MT implementations: read the full chapter (~750
lines).

---

## §4.22 Summary table

| §  | Chapter                            | Density | Depends on               | Profile    | Audience |
|----|------------------------------------|---------|--------------------------|------------|----------|
| 01 | Lexical                            | low     | §00                      | Kernel     | I        |
| 02 | Syntax                             | low     | §01                      | Kernel     | I        |
| 03 | Atoms                              | medium  | §02                      | Kernel     | T I C    |
| 04 | Matching ★                         | high    | §03                      | Kernel     | T I C    |
| 05 | Spaces                             | medium  | §04                      | Kernel     | T I C    |
| 06 | Kernel SOS ★                       | high    | §03 §04 §05              | Kernel     | T I C    |
| 07 | Top-level interpreter ★            | high    | §06 §08                  | Kernel     | T I C    |
| 08 | Type system                        | medium  | §03 §04 §05              | Kernel     | T I C    |
| 09 | Modules                            | medium  | §05 §10                  | Kernel     | I C      |
| 10 | Runner                             | low     | §07 §09                  | Kernel     | I        |
| 11 | Stdlib core                        | medium  | §06 §07 §08 + Appendix H | Core       | I        |
| 12 | Stdlib atoms                       | medium  | §06 §11                  | Core       | I        |
| 13 | Stdlib arithmetic                  | medium  | §06 §08 §11              | Core       | I        |
| 14 | Stdlib space                       | medium  | §05 §06 §11 §21          | Core       | I        |
| 15 | Stdlib debug                       | low     | §03 §06 §11              | Core       | I        |
| 16 | Stdlib strings                     | low     | §06 §08                  | Core       | I        |
| 17 | Builtin modules (gated by feature) | medium  | §05 §11–§16 §21          | Full       | I C      |
| 18 | Grounded FFI                       | medium  | §03 §04 §08              | Full       | I T      |
| 19 | Bisimilarity ★                     | high    | §06 §07 §03              | (criterion)| T I C    |
| 20 | Conformance                        | low     | §19                      | (test)     | I C      |
| 21 | Concurrency                        | high    | all earlier              | (sub-prof) | I C      |

(Density ratings are subjective; treat as approximate.
Audience: T = theorist, I = implementer, C = conformance-checker.)

---

## 4.23 What to read next

- **You want appendix-by-appendix summaries.** Go to
  [`05-appendix-map-A-H.md`](05-appendix-map-A-H.md).

- **You want to understand profiles before reading
  chapters.** Go to
  [`06-conformance-profiles.md`](06-conformance-profiles.md).

- **You want a worked walkthrough of one stdlib op.** Go to
  [`examples/reading-a-stdlib-op.md`](examples/reading-a-stdlib-op.md).

- **You want to start implementing a runtime.** Go to
  [`08-implementer-workflow.md`](08-implementer-workflow.md).
