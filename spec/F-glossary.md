# Appendix F — Glossary

This appendix is **informative**. It provides concise definitions for the
terms used throughout the specification, with cross-references to the
normative section where each term is defined.

## A

**α-equivalence** — The congruence that identifies atoms differing only in
the *names* of their variables. Two atoms `a` and `b` are α-equivalent,
written `a ≡α b`, if there is a name bijection `ρ` on their free variables
such that after renaming, `a` and `b` are structurally identical. §04.8.

**α-renaming** — Replacing a variable name by a fresh one throughout an atom.
See §04.8.

**Applicative order** — An evaluation strategy in which arguments are
evaluated before the function body. Contrast *normal order*. MeTTa's
`metta()` top-level evaluator is applicative by default; the kernel's `eval`
is normal order, with `chain` used to introduce applicative steps where
desired. §06.

**Arity** — The number of direct child atoms in an expression used for a
function call, excluding the head. `(+ 1 2)` has arity 2.

**Atom** — The fundamental data value of MeTTa. There are four kinds of
atoms: Symbol, Variable, Expression, and Grounded. §03.

**Atomspace** (also **Space**) — A container of atoms that supports the
operations `add-atom`, `remove-atom`, `get-atoms`, `match`, `query`.
See §05.

**AutoGroundedAtom** — A grounded atom automatically wrapping a Rust value
of type `T` that implements `'static + PartialEq + Clone + Debug`. Its type
atom is derived from the Rust type name; its matching is by equality; it
is not executable. §03.5, §18.

## B

**Bag** — Multi-set. See *multi-set*.

**Bindings** — A finite partial map associating variable atoms with either
(a) atom values or (b) equivalence classes of other variables (union-find
style). Bindings are the results of matching; applying bindings to an atom
substitutes resolved variables. §04.1.

**BindingsSet** — A multi-set of Bindings. Used as the return type of the
matching algorithm because matching with custom-grounded atoms may produce
multiple incompatible binding sets. §04.2.

**Bisimilarity** — An equivalence relation between two executions (or two
implementations) under which the observable behaviour is identical. §19.

## C

**CachingMapper** — The HE helper that implements shared-ID
preservation during `make_variables_unique`: a single-pass rename of
a compound atom that assigns the same fresh ID to every occurrence
of the same `(name, old_id)` pair. §03.3.

**Chain** — (1) The kernel instruction `(chain e x t)` that evaluates `e`,
binds the result to `x`, and yields `t[result/x]`. §06.6. (2) Any linear
sequencing construct.

**Custom matcher** — An optional function on a grounded atom that
overrides the default equality-based matching. Exposed via
`as_match()` returning `Option<&dyn CustomMatch>`; when present,
the kernel's matching dispatches to `match_(other)` for that atom.
§04.1.1, §18.3.

**Collapse** — To reduce a non-deterministic branch set into a single atom
carrying a multi-set of results. Two collapse operators exist:
`collapse-bind` (§06.11, kernel) and `collapse` (§11.9, stdlib).

**Configuration** — The state `⟨P, F, Σ, μ⟩` of the kernel interpreter. §06.3.

**Conformance** — The property of an implementation adhering to the spec
for its declared profile. §20.

**Cons-atom** — Prepend head to a tail expression: `(cons-atom h (t₁ … tₙ))
= (h t₁ … tₙ)`. §06.8.

**Context space** — The current space during evaluation. Reified by the
kernel operation `(context-space)`. §06.15.

**CustomGroundedAtom** — A grounded atom whose type, matching, or
executability has been overridden via the `Grounded` trait. §03.5, §18.

## D

**Adequacy** — The theorem linking a denotational semantics to an
operational one: both agree on observable behaviour. In MeTTa, §G.5.1
asserts adequacy of Appendix G's denotational model with respect to
§06's operational semantics under sub-profile ST. §G.5.

**Denotational semantics** — A mathematical model that assigns each
syntactic construct a value in a semantic domain (here, a monadic
state-indexed multiset). Parallel to the operational semantics of
§06. See Appendix G.

**Decons-atom** — Split a non-empty expression into its head and tail:
`(decons-atom (h t₁ … tₙ)) = (h (t₁ … tₙ))`. §06.9.

**Dependent type** — A type that depends on a value, e.g. `(Vec Int 3)`.
MeTTa's type system supports dependent types through unification during
type matching. §08.7.

**Directive** — A top-level program element. Either an add-atom directive
(bare atom) or an eval directive (prefixed with `!`). §10.

**DynSpace** — A dynamic-dispatch wrapper around an atomspace
implementation, permitting runtime polymorphism across Space implementations.
§05.5.

**DistributedSpace** — A reserved sub-type of `SpaceType` for spaces
backed by distributed/replicated storage (e.g., DAS, §17.4). Values
MAY observe the weakened rule EVENTUAL-L-SPACE (§21.3.1) instead of
per-space linearizability. §5.4.1.

**das_replica_state** — A spec-3.0 conformance test metadata flag
(§17.4 "Conformance test metadata"). Values: `converged` (test
performs a `das-barrier!` before observation; cross-replica result
equality is required) or `mid-flight` (test observes pre-barrier
state; cross-replica divergence permitted). Tests omitting the flag
are interpreted as if `converged`.

**DAS-CONVERGENCE** — The CRDT-style convergence guarantee for
`DistributedSpace`-typed spaces: when the network is quiescent, all
replicas converge on the same atom-set and vector clock.
§21.3.1.5.

## E

**Elaboration** — The process of expressing a stdlib operation in terms of
kernel instructions. For MeTTa-defined stdlib ops, the elaboration is given
in `stdlib.metta` (Appendix H, spec-3.0).

**EVENTUAL-L-SPACE** — The weakening of L-SPACE (per-space
linearizability) for `DistributedSpace`-typed spaces. Specifies
eventual delivery, causal consistency, no global instantaneous
snapshot, per-replica monotonicity, and cross-replica synchronisation
via `das-barrier!`. §21.3.1.4.

**Empty** — The atom whose appearance in a branch causes the interpreter
to drop that branch from the final results. Distinct from `()` (unit) and
from `NotReducible`. §06.2.

**ErrorDescription** — A stdlib-declared type atom (`(: ErrorDescription
Type)`) whose role is the codomain of the error-code constructors
`BadType`, `BadArgType`, and `IncorrectNumberOfArguments`. Distinct from
`ErrorType` (type of whole `(Error …)` expressions). §C.10.

**ErrorType** — The type of `(Error …)` expressions; a stdlib-declared
`Type`-kinded atom (`(: ErrorType Type)` at `stdlib.metta:10`). Distinct
from `ErrorDescription`, which types the error code. §C.10.

**Eval** — (1) The kernel instruction `(eval a)` that takes one evaluation
step. §06.4. (2) The `!` top-level directive that triggers evaluation. §10.2.

**EXEC_SYMBOL** — The distinguished atom produced by the parser to
mark `!`-prefixed directives. The runner's ADD→INTERPRET state
machine transitions on seeing `EXEC_SYMBOL`. §10.14.1.

**Expression atom** — A compound atom composed of a (possibly empty) list
of child atoms, e.g. `(+ 1 2)` or `()`. §03.4.

## F

**Frame depth** — The number of parent-chained stack frames from
the current frame to the root of the plan. Governs the stack-overflow
check at `metta`-boundary steps. §06.1.1, §06.3.3.

**Free variable** — A variable `x` in an atom `a` is free if no enclosing
construct binds it. In MeTTa, the only variable-binding constructs are
those of the matching algorithm (`match`, `unify`); lexical binding at
parse time is not part of the language. §04.

**Function atom** — An atom with a function type (constructed with `->`),
conventionally the head of an expression that applies the function. §08.3.

**Function directive** — An equation `(= pattern body)` added to a space,
used by `eval` to rewrite pattern-matching expressions. §02.6, §10.3.

## G

**Grounded atom** — An atom that wraps an opaque host-language (Rust)
value and may be executable, have custom matching, or bear a custom type.
§03.5.

**GroundingSpace** — The reference in-memory Space implementation of MeTTa
HE. §05.7.

## H

**Happens-before** (`<_hb`) — A partial order over operations capturing
the constraint "operation A's effects must be visible at the start of
operation B." Constructed from program-order, space linearization, state
operations, and the optional concurrency primitives. §21.1.

**Head** — The first child of a non-empty expression atom; conventionally,
the operator or function in an application. §03.4.

## I

**Import** — The act of loading a module and making its space and tokenizer
entries available in the current module. §10.5.

**Informative** — (Of text in this spec.) Provided for understanding but
not binding on implementations. §00.2.

**Inf** — A `Number::Float` atom whose value is IEEE 754 positive
infinity (produced by, e.g., `(/ 1.0 0.0)`). Not parseable as source
syntax; emitted by arithmetic. See §1.6.5, §13.5.1.

**Internal helper** — A stdlib symbol whose first non-operator
character is `_` (underscore), or a pre-convention symbol listed in
§B.5.1. Reserved for implementation use; user programs MUST NOT
redefine them; conformance tests MUST NOT directly invoke them.
§11.0.1.

## K

**Kernel** — The set of 13 minimal-MeTTa instructions (§06) that are
interpreted directly by the interpreter without rewriting through stdlib
equations. §06.

**Kind** — The type of a type. MeTTa's only built-in kind is `Type`,
used as the classifier for base types and parametric type constructors
(e.g., `(: Either (-> Type Type Type))`). §08.1a.

**Kwargs** — A Python-side convention for carrying keyword arguments
through a grounded atom call: an expression whose head is the literal
symbol `Kwargs` is unwrapped to Python kwargs by `OperationAtom`
with `unwrap=True`. §18.14.6.

## L

**List-state monad** — The monad `M(a) := State → [(a × State)]` used
as the semantic domain for Appendix G's denotational model. Combines
non-deterministic branching (list/multiset) with threaded state
(heap, output, fresh-ID counter). §G.2.11.

**Let** (and **let\***) — Stdlib operations `(let p v body)` and
`(let* ((p₁ v₁) … (pₙ vₙ)) body)` that pattern-match values `v` against
patterns `p` and evaluate `body` under the resulting bindings. §11.3.

**Linearization point** — The instant between invocation and return at
which a synchronisation operation's effect becomes visible to every
thread. §21.4.

**Linearizability** — The concurrency-correctness condition under which
operations on a shared object appear to take effect at single instants
(linearization points) consistent with happens-before. §21.3.

**Loop-free bindings** — Bindings `θ` for which resolving each variable
terminates (no cyclic variable-to-variable paths, no atom cycles). §04.6.

## M

**Match** — (1) The matching *relation* `a ≈ b ⊣ θ`. §04. (2) The stdlib
operation `(match space pattern template)`. §14.3.

**Meta-type** — One of the five top-level classifications of atoms:
`Atom`, `Symbol`, `Variable`, `Expression`, `Grounded`. §08.6.

**ModId** — An opaque integer identifying a loaded module for the
lifetime of a runner execution. Reserved values: `ModId::TOP = 0`
(the top module), `ModId::INVALID = usize::MAX`. §9.2.2.

**ModuleLoader** — The trait that supplies the hooks (`load`,
`prepare`, `pkg_info`, `get_resource`, `load_tokens`) called by the
runner during module load. §9.4.1.

**Module** — A named collection of MeTTa code and its associated space,
tokenizer entries, and dependencies. §09.

**ModuleSpace** — The dependency-aware wrapper around a module's raw
space; queries against a ModuleSpace also see the dependency
modules' atoms. §9.5.

**MOPS** — *Meta-MeTTa Operational Semantics*, an earlier theoretical
formulation of MeTTa's semantics. §00.7.

**M-METTA-INVOKE-KERNEL** — The bridge rule (introduced in spec-3.0
alongside the §07 SOS rewrite) connecting the §07 top-level
interpreter SOS to the §06 kernel SOS. Each top-level
`metta_call`-spawned plan element ultimately reduces via the kernel
multistep `C^06_init ⇒*₆ C^06_final`; the bridge rule consumes the
finished list and returns it to the top-level configuration. §7.12.

**Multi-set** — An unordered collection in which repeated elements are
distinguished. The observable result set of a MeTTa program is a
multi-set. §06.3, §19.

## N

**NaN** — A `Number::Float` atom whose value is IEEE 754
"Not a Number" (produced by, e.g., `(/ 0.0 0.0)` or `(sqrt-math -1.0)`).
All comparisons involving NaN return `False`; it propagates through
arithmetic. Not parseable as source syntax. §1.6.5, §13.5.1, §13.5.2.

**Narrowing** — Restricting bindings to a subset of variables (dropping
bindings for variables not in the subset). Used to project match results.
§04.7.

**NoReturn** — The error code returned when a `function` body reaches a
terminal value that is not of the form `(return x)`. §C.6.

**Non-determinism** — The capacity of a kernel instruction (notably `eval`
against a space with multiple matching equations, and user-defined
grounded-atom matching) to produce multiple result branches. The
observable is the *multi-set* of all branch outcomes. §06.3, §19.

**Normal order** — Evaluation strategy in which an argument is substituted
into a function's body without prior evaluation; the argument is evaluated
only if and when its value is needed. MeTTa's kernel `eval` is normal
order. §06.

**Normative** — (Of text in this spec.) Binding on conforming
implementations. §00.2.

**NotReducible** — The atom returned when `eval` finds no applicable
equation; the atom is returned as-is rather than being removed. §06.2.

## O

**Observational equivalence** — The relation ≡ on program executions used
as the bisimilarity criterion. Two executions are observationally
equivalent iff they produce the same multi-set of result atoms (modulo α),
the same multi-set of error atoms (modulo α), and the same ordered
sequence of observable side effects. §19.

**Occurs check** — The check that a variable does not appear inside the
value it is being bound to, preventing infinite terms. §04.6.

## P

**PkgInfo** — A module's metadata record: name, SemVer version,
`strict` flag, and the `deps` map of named dependencies. §9.11.

**Plan** — The LIFO sequence `P` in a kernel configuration, holding
alternatives yet to be evaluated. §06.3.

**Pragma** — A runner-level directive setting implementation-affecting
parameters (e.g. `(pragma! max-stack-depth 512)`). §10.6.

**pragma_lookup** — The per-module pragma resolution function
(introduced in spec-3.0): walks the module's `import_chain` from
current module to root, returning the first defined value or the
documented default. The corresponding inference rule is
`E-PRAGMA-LOOKUP`. §9.8.2.

**Profile** — A conformance class: Kernel, Core, or Full. §00.3.

## Q

**Query** — An atom supplied to a Space's `match`/`query` operation;
typically contains variables that the matching algorithm binds. §05.3.

## R

**Reduce** — Synonym for "evaluate one step". §06.4.

**Replica** — A node of a `DistributedSpace`-typed space. Each
replica holds a local atom-set `Σ_i`, a vector clock `VC_i`, and a
pending mutation queue `Q_i`. Replicas are connected by a network
that delivers tagged mutations between them. §21.3.1.1.

**Replica state machine** — The vector-clock-based model formalising
how mutations propagate between replicas of a `DistributedSpace`,
when they become visible, and how cross-replica happens-before is
established. Introduced in spec-3.0 to formalise EVENTUAL-L-SPACE.
§21.3.1.

**ResourceKey** — A discriminator for a module's non-MeTTa assets
(`MainMettaSrc`, `Version`, `Authors`, `Description`, `Custom(k)`).
Used via `ModuleLoader::get_resource`. §9.4.2.

**Return** — The kernel instruction `(return a)` that exits the nearest
enclosing `function` with `a` as the result. §06.10.

**Runner** — The top-level driver that reads a MeTTa source stream,
dispatches directives, evaluates `!`-prefixed atoms, and accumulates
results for the user. §10.

## S

**S-expression** — A parenthesized, space-separated tree of atoms. MeTTa's
concrete syntax. §02.

**Serializer bridge** — The optional mechanism by which grounded
atoms support persistence, hashing, or cross-host-type comparison.
Exposed via the `Serializer` trait with four primitives
(`bool`, `i64`, `f64`, `str`); the `Hasher` bridge reuses it to
derive grounded atom hashes. §18.5.

**Sealed** — The stdlib operation `(sealed (x₁ … xₙ) body)` that renames
the listed variables freshly, preventing variable capture. §11.5.

**Side effect** — Any observable change outside the result multi-set: a
space mutation, stdout emission, file I/O, etc. §19.1.

**Signature** — The function type associated with a function atom, of the
form `(-> A₁ … Aₙ R)`. §08.3.

**SOS** — *Structural Operational Semantics*. Style of operational
semantics based on inference rules over syntax. §06.

**Space** — See *Atomspace*.

**Stack frame** — An element of the kernel plan, holding the current
atom, parent frame, return handler, local variables, and finished flag.
§06.3.

**StateMonad** — A parametric type constructor `(-> Type Type)` for
a mutable state cell. `new-state`, `change-state!`, and `get-state`
are the canonical operations. §14.5.

**Stdlib vs Corelib** — HE ships two stdlib-flavoured modules:
`corelib` (Rust built-ins) and `stdlib` (MeTTa layer on top of
`corelib`). New modules auto-import both unless suppressed. §9.10.1.

**StackOverflow** — Error code produced when the depth of nested stack
frames exceeds the configured maximum. §C.5.

**Stdlib** — The standard library: operations specified in §11–§16. §11.

**Sub-profile** — A concurrency-orthogonal conformance dimension on
top of Kernel/Core/Full. Values: ST (single-threaded), MT-Shared
(concurrent threads with shared spaces), MT-Partitioned (concurrent
threads with one-thread-owns-one-space). §21.2.

**SpaceEvent** — Discriminated union of mutation kinds delivered to
`SpaceObserver` handlers: `Add(Atom)`, `Remove(Atom)`, or
`Replace(Atom, Atom)`. §5.8.

**SpaceObserver** — A host-language callback registered on a space
via `register_observer`. Its `notify(event)` method is invoked
synchronously on every mutation, on the mutating thread, in
registration order per-mutation. §5.8.

**ObserverRef** — The handle returned by `register_observer`; dropping
it unregisters the observer. §5.8.3.

**Subtyping** — The relation `T₁ <: T₂` meaning values of `T₁` may be
used wherever `T₂` is expected. §08.4.

**Superpose** — (1) The stdlib operation `(superpose (a₁ … aₙ))` that
returns each `aᵢ` as a separate alternative. §11.9. (2) The kernel
operation `(superpose-bind …)` that restores alternatives from a
collapsed form. §06.12.

**Symbol atom** — An atom that is a name. Two symbol atoms are equal iff
their names are equal. §03.2.

**SyntaxNode** — A node in the parse-tree intermediate form exposed by
the optional (Full-profile) two-phase front end. Preserves byte ranges,
comments, whitespace, and error markers for editor tooling and error
reporting. Projected to atoms via `as_atom(tokenizer)`. §2.1.1, §A.11.

## T

**Thread** — An abstract unit of concurrent execution. Not bound to any
specific OS or runtime concurrency primitive. §21.1.

**ThreadHandle** — Grounded type returned by `spawn!` (sub-profile MT)
and consumed by `await!`. §21.13.1.

**Tokenizer** — A table of `(regex, constructor)` pairs that determines
whether a WORD or STRING token becomes a grounded atom. §01.6.

**Top-level** — The outermost context, where directives are processed.
§10.

**Turing-complete** — A property of the kernel: a Turing machine is
directly encodable using the 13 kernel instructions alone. §D.3.

**Type** — An atom that classifies other atoms via `(: atom type)`
declarations. §08.

**Type context** — A subspace containing only typing atoms (those with
head `:`). §08.

**Type matching** — The judgment `Σ ⊢ T₁ ≈ᵀ T₂ ⊣ θ` that unifies two
types producing bindings. §08.4.

## U

**Unify** — (1) The kernel instruction `(unify a p then else)`. §06.7.
(2) The match relation `a ≈ b ⊣ θ`. §04.

**Unit atom** — The empty expression `()`. Conventionally the return
value of side-effect-only operations. Its type is the unit type `(->)`
(§8.1c). §03.5, §8.1c.

**Unit type** — The one-child expression `(->)` (the arrow symbol
alone). The sole canonical inhabitant is `()`. Distinct from any
function type `(-> A₁ … Aₙ R)` (which has at least two children) and
from any reserved symbol named `Unit` (which does not exist). §8.1c.

**%Undefined%** — The default type atom: matches any required type.
Used when an atom has no declared type. §08.5.

## V

**Variable (atom kind)** — One of the four atom kinds (§03); an atom
whose value is a placeholder to be bound by matching. Written `$name`
in concrete syntax. An atom of this kind has a `(name, ID)` pair as
its content. Not to be confused with the **meta-type `Variable`**
(see next entry). §03.3.

**Variable (meta-type)** — The meta-type atom `(sym Variable)`
returned by `get-metatype` on any atom whose kind (§03) is Variable.
Meta-types classify atoms at a coarser granularity than types: there
are exactly five meta-types (§3.7 — Symbol, Variable, Expression,
Grounded, plus the `%Undefined%` marker). Do not confuse "Variable
(meta-type)" with "Variable (atom kind)" — the former is a type-like
atom used in reflective pattern matching (e.g.,
`(case (get-metatype $x) ((Variable …) …))`), the latter is the kind
classification of an atom as determined by its structure. §08.6.

**Variable atom** — Deprecated alias for **Variable (atom kind)**;
retained for older cross-references. Prefer the disambiguated form.

**Variables (frame-local)** — The set of variable atoms in scope at a
given stack frame. Used for correct α-renaming during chain/function.
§06.3.

**Vector clock** — `VC_i ∈ ℕ^n`, where `n` is the number of replicas
in a `DistributedSpace`. `VC_i[j]` is the count of mutations from
replica `R_j` that replica `R_i` has observed. Vector clocks induce
the cross-replica happens-before relation `→_hb_DAS` via pointwise
order: `e₁ →_hb_DAS e₂ ⟺ VC(e₁) ≤ VC(e₂) ∧ VC(e₁) ≠ VC(e₂)`.
§21.3.1.1, §21.3.1.3.

## W

**Weak bisimilarity** — The observational-equivalence criterion for
conformance (§19). Contrast *strong bisimilarity*, which matches lockstep
internal steps and is informative only.

**Word token** — A non-whitespace, non-terminator sequence of characters
in the lexer output. Becomes a symbol or grounded atom depending on the
tokenizer. §01.4.
