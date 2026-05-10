# Appendix G — Denotational Semantics

**Informative throughout.** §06 (kernel semantics, small-step SOS) is
the authoritative operational definition of MeTTa kernel evaluation.
This appendix presents a parallel denotational model that agrees with
§06 via the adequacy theorem §G.5.1. The model is provided to
(a) enable equational reasoning about programs,
(b) serve as a mechanisation target (§D.7),
(c) bridge to mathematical treatments of MeTTa semantics (MOPS,
    §0.7).

Implementations MUST satisfy §06 and §07. Satisfying the denotational
definitions here is a theorem (adequacy), not a separate conformance
requirement.

## G.1 Scope and informative status [I, layer note added in spec-3.0]

This appendix covers:

- **Included:** the 13 kernel operations of §06 under sub-profile ST
  (§21.2). The denotations are expressed monadically with explicit
  state.
- **Out of scope:** concurrent schedules (§21 under MT sub-profiles),
  which require a resumption monad or equivalent; a denotational
  treatment is future work (§G.8).
- **Out of scope:** the §07 top-level interpreter SOS layer
  (introduced as inductive rules in spec-3.0). See §G.1.1 for the
  layered relationship and §G.5.4 for adequacy at the top-level
  layer.
- **Out of scope:** mechanised proofs. The adequacy theorem is stated
  with a proof sketch; full mechanisation in Rocq/Coq is future work
  per §D.7.

The treatment uses the **list-state monad** `M(a) := State → [(a ×
State)]` with a lifted bottom (`⊥`) to model non-termination. Grounded
atoms are modelled as opaque functions satisfying the §18 contract.

### G.1.1 Two-layer SOS structure [I, spec-3.0]

Spec-3.0 reorganises the operational semantics into two distinct
layers:

- **§07 — top-level interpreter SOS** (`→ᵗ`): the dispatch layer
  invoked by user `metta()` calls. Performs type-driven dispatch,
  argument evaluation order, error filtering, and recursion through
  itself. Configurations are top-level `C^top` (§7.2). Rules:
  `M-METTA-*`, `M-EXPR-*`, `M-FUNC-*`, `M-CAST-*`, `M-CALL-*`,
  `M-CHECK-*`.
- **§06 — kernel SOS** (`→`): the 13 minimal instructions
  (`eval`, `chain`, `unify`, `function`, `return`, `cons-atom`,
  `decons-atom`, `collapse-bind`, `superpose-bind`, `metta`,
  `context-space`, `call-native`, `evalc`). Configurations are
  kernel `⟨P, F, Σ, μ⟩` (§6.1).

The two layers are connected by the bridge rule
`M-METTA-INVOKE-KERNEL` (§7.12), which spawns a kernel multistep
`C^06_init ⇒*₆ C^06_final` and consumes the resulting finished
list back into the top-level configuration.

Appendix G's denotations primarily target the §06 kernel layer.
Adequacy at §06 (Theorem G.5.1) is the foundational claim;
adequacy at §07 follows compositionally via the bridge rule, as
discussed in §G.5.4 (informative).

## G.2 Semantic domains [I]

```
§G.2.1  D_Atom                   — the syntactic atoms of §03
        D_Atom := SymbolAtom
               ⊎ VariableAtom
               ⊎ ExpressionAtom [D_Atom]
               ⊎ GroundedAtom OpaquePayload

§G.2.2  D_VarID := ℕ              — per §03.3 fresh-ID counter
        D_Var   := (Name, D_VarID)

§G.2.3  D_Binding                 — one assignment function (§04.2.1)
        D_Binding := PartialMap(D_Var → D_Atom) × UnionFind(D_Var)
                     subject to invariants I1-I3 (§04.2.2)
        D_Binding_good := { θ ∈ D_Binding | ¬ has_loops(θ) }

§G.2.4  D_BindingsSet
        D_BindingsSet := MultiSet(D_Binding_good)     — §04.5

§G.2.5  D_Space
        D_Space := MultiSet(D_Atom)                   — §05.1

§G.2.6  D_SpaceID                — abstract space identity
        D_Heap     := SpaceID → D_Space               — finite map

§G.2.7  D_Event
        D_Event := StdoutWrite(String)
                 | StderrWrite(String)
                 | SpaceMutation(D_SpaceID, MutOp)
                 | FileEvent(…)
                 | NetEvent(…)                        — per §19.1.3

§G.2.8  D_Output := [D_Event]      — append-only list

§G.2.9  D_State := ⟨
           heap : D_Heap,
           out  : D_Output,
           fresh: ℕ,               — §06.3.1 fresh-ID counter
           cur  : D_SpaceID,       — current-context space (§06.15)
           mu   : ModuleCtx        — §06.1 μ (pragmas, tokenizer)
        ⟩

§G.2.10 D_ResultSet⊥ := MultiSet(D_Atom × D_State) ⊎ {⊥}
                       where ⊥ marks non-termination (strict, flat)

§G.2.11 M(a) := D_State → MultiSet(a × D_State) ⊎ {⊥}
              — list-state monad with divergence

§G.2.12 [[·]] : D_Atom × D_Binding → M(D_Atom)
              — the semantic function: maps an atom and a binding
                environment to its denotation
```

Monad operations used throughout (with the standard notation):

```
return_M : a → M(a)
return_M v        := λ s. {{ (v, s) }}

bind_M   : M(a) → (a → M(b)) → M(b)
bind_M m k        := λ s.
  match m s with
  | ⊥                      → ⊥
  | {{ (v₁,s₁), (v₂,s₂), … }} →
      let branches = [ k vᵢ sᵢ | i = 1,2,… ] in
      if any branch = ⊥ then ⊥ else ⊎ᵢ branches

plus_M   : M(a) → M(a) → M(a)
plus_M m n        := λ s. m s ⊎ n s      — multiset union (⊥ strict)

zero_M   : M(a)
zero_M            := λ s. {{}}             — dropped branch

get_fresh : M(ℕ)
get_fresh         := λ s. {{ (s.fresh, s[fresh := s.fresh + 1]) }}

emit     : D_Event → M(())
emit e            := λ s. {{ ((), s[out := s.out ++ [e]]) }}

read_heap  : D_SpaceID → M(D_Space)
write_heap : D_SpaceID → D_Space → M(())
with_cur   : D_SpaceID → M(a) → M(a)    — temporarily set s.cur
```

Because MeTTa's non-determinism is finitely branching at every kernel
step (§04.5, §06.4), the list (multiset) monad suffices. A Plotkin
powerdomain lift is only needed for infinitary branching and is
unnecessary here.

## G.3 Kernel-op equations [I]

Each subsection gives the denotational equation for one kernel op,
with a §06 back-reference. `apply(θ, a)` is §04.5.1; `⊕` is Bindings
merge (§04.4.3); `match(a, p)` is the matching relation of §04.3.

### G.3.1 `eval` — §06.4

```
[[(eval a)]]_θ = λ s.
  let a' = apply(θ, a) in
  case a' of
    | (g args…) where g is an executable grounded atom   — §06.4.1
        →  let rs = g.execute_bindings(args') in
           match rs with
           | Ok ⟦(r_i, b_i_opt)⟧ →
               ⎧ if ⟦⟧ = ε: {{ (Empty, s) }}  — §06.4.1 empty fall-through
               ⎨ else:
               ⎩   ⎰ for each (r_i, b_i_opt):
                   ⎱   let Θ_i = match b_i_opt with
                             | None | Some(ε) → { θ }
                             | Some(b)        → b ⊕ θ           (filtering loops per §04.6)
                       for each θ_i ∈ Θ_i:
                         if is_function_op(r_i):
                           [[(function body_of(r_i))]]_{θ_i} s
                         else:
                           return_M (r_i) s_after(θ_i)
           | Err(Runtime(m))  →  {{ ((Error a' m), s) }}         — §06.4.2
           | Err(NoReduce)
           | Err(IncorrectArgument) → {{ (NotReducible, s) }}     — §06.4.3
    | a' when a' is itself an embedded kernel op          — §06.4.5
        →  [[a']]_θ s
    | (eval) | (eval a₁ a₂ …) with arity ≠ 2               — §06.4.6
        →  {{ ((Error a' "expected: (eval <atom>)"), s) }}
    | _ otherwise                                          — §06.4.4 E-EVAL-QUERY
        →  let X = fresh_var(s) in
           let (space_s, s') = read_heap(s.cur, s) in
           let Θ_raw = query(space_s, (= a' X)) in
           let Θ     = {{ θ' | θ'' ∈ Θ_raw,  θ' ∈ θ'' ⊕ θ,
                              ¬ has_loops(θ') }} in
           if Θ = ε then {{ (NotReducible, s') }}
           else      ⊎_{θ' ∈ Θ} {{ (apply(θ', X), s'') }}
```

The multiset union ⊎ corresponds to the list-monad bind; each
(result, bindings) pair produces one alternative. `Empty` atoms are
pruned at the top level (§G.4).

### G.3.2 `evalc` — §06.5

```
[[(evalc a S)]]_θ  = λ s.
  case resolve(S) of
    | Some(space_id) →  [[(eval a)]]_θ s' where s' = s with query_space := space_id
                         (note: s'.cur is UNCHANGED; only the E-EVAL-QUERY
                          lookup consults space_id)
    | None           →  {{ ((Error (evalc a S) "expected: (evalc …)"), s) }}
```

Unlike earlier drafts, there is NO `with_cur` wrapper: `evalc` does
NOT install `S` as the ambient context space, so `(context-space)`
inside the body still returns the enclosing `cur`. HE matches this
behaviour; see §06.5 Note.

### G.3.3 `chain` — §06.6

```
[[(chain A x B)]]_θ = λ s.
  bind_M ([[A]]_θ s)
         (λ (v, s'). [[apply(θ[x ↦ v], B)]]_{θ[x ↦ v]} s')
```

The monadic `bind` directly models §06.6.2: evaluate `A`, bind the
result to `x` in both the environment and the template, then
evaluate `B[v/x]`. Empty, NotReducible, Error, and `()` all
substitute normally; `chain` does NOT short-circuit on them (§06.6.6).

Arity errors are handled analogously to `eval` (§G.3.1 last clause).

### G.3.4 `unify` — §06.7

```
[[(unify a p t e)]]_θ = λ s.
  let a' = apply(θ, a), p' = apply(θ, p) in
  let Θ = {{ θ' | θ_m ∈ match(a', p'),  θ' ∈ θ_m ⊕ θ,
                 ¬ has_loops(θ') }} in
  if Θ = ε then [[e]]_θ s                                  — E-UNIFY-FAIL
  else     ⊎_{θ' ∈ Θ} [[apply(θ', t)]]_{θ'} s              — E-UNIFY-MATCH
```

The failure branch uses the ORIGINAL bindings `θ` (§06.7.1); only
match-success branches see merged bindings.

### G.3.5 `cons-atom` — §06.8

```
[[(cons-atom h (t_1 … t_n))]]_θ  = λ s.
  return_M (h t_1 … t_n) s
[[(cons-atom h T)]]_θ with T not an expression =
  λ s. return_M ((Error (cons-atom h T) "expected …")) s
```

Pure and total.

### G.3.6 `decons-atom` — §06.9

```
[[(decons-atom (h t_1 … t_n))]]_θ = λ s.
  return_M ((h (t_1 … t_n))) s                             — E-DECONS
[[(decons-atom ())]]_θ = λ s.
  return_M ((Error (decons-atom ()) "…")) s                — E-DECONS-EMPTY
```

### G.3.7 `function` and `return` — §06.10

```
[[(function body)]]_θ = λ s.
  fix_M (λ f body' s'.
    bind_M ([[body']]_θ s')
           (λ (r, s''). case r of
              | (return v)               → return_M v s''        — E-FUN-RETURN
              | r' when is_embedded(r')  → f r' s''              — E-FUN-LOOP
              | _                         → return_M
                  ((Error ancestor NoReturn)) s''))              — E-FUN-NO-RETURN
  body s
```

where `fix_M` is the least fixed point of a continuous functional on
`M(a)` (equivalently, a Rocq `CoFixpoint` returning a stream, or a
fuel-indexed `Fixpoint`). Non-termination of `function` corresponds
to `⊥` in `fix_M`'s image (§G.2.10).

`return` outside a `function` context is data:

```
[[(return r)]]_θ = λ s. return_M (return r) s
```

(the `(return r)` expression is an ordinary atom; only the `function`
combinator pattern-matches on it).

### G.3.8 `collapse-bind` — §06.11

```
[[(collapse-bind a)]]_θ = λ s.
  let W = [[a]]_θ s in
  if W = ⊥ then ⊥
  else
    let alts = {{ (r_i, θ_i) | (r_i, θ_i, s_i) ∈ W, r_i ≠ Empty }} in  — §06.11.4
    let alts_ordered = list_of(alts)    — some order; §06.11.4 impl-defined
    let wrapped = (alts_ordered_1 … alts_ordered_n)
                   where alts_ordered_i = ((r_i)
                                           (θ_i as grounded bindings atom))
    let s_final = merge_states({s_i}ᵢ)   — concatenate side-effect streams
                                          — in some happens-before-consistent order
    return_M wrapped s_final
```

`Empty`-pruning at `alts` matches §06.11.4. The ordering of
alternatives in `alts_ordered` is implementation-defined per §06.11.4
(§19.9.1 caveat).

### G.3.9 `superpose-bind` — §06.12

```
[[(superpose-bind ((r_1 b_1) … (r_n b_n)))]]_θ = λ s.
  ⊎_{i=1..n}  case b_i ⊕ θ of
               | ε        → zero_M          — inconsistent; pruned
               | {θ_i, …} → return_M r_i s (with bindings θ_i)
```

Composition identity (§06.12.3):

```
[[(superpose-bind (collapse-bind a))]]_θ  =  [[a]]_θ
```

is a theorem (proof: direct from §G.3.8 and §G.3.9 by multiset
reconstruction) and is listed in §G.5.3.

### G.3.10 `metta` — §06.13

```
[[(metta a T S)]]_θ = λ s.
  if s.depth ≥ max_stack_depth(s.mu) ∧ max_stack_depth ≠ 0     — §06.3.3
    then return_M ((Error (metta a T S) StackOverflow)) s
  else
    let s' = s[depth := s.depth + 1] in
    [[metta_impl_denot(a, T, S)]]_θ s'
    — note: `s'.cur` is UNCHANGED. The space `S` is threaded through
      to `metta_impl_denot` and consulted for queries and type lookups,
      but `(context-space)` inside the body still returns the enclosing
      `cur`. See §06.5 Note and §06.13 for the operational mirror.
```

`metta_impl_denot` is the denotational transliteration of §07.2's
algorithm, given recursively on the structure of `a`. Mechanisation
would use mutually-recursive `Fixpoint`s on a well-founded measure
(stack-depth-budget and atom-size).

### G.3.11 `context-space` — §06.15

```
[[(context-space)]]_θ = λ s.
  return_M (grounded(heap(s, s.cur))) s
```

Pure; reads the `cur` component of state.

### G.3.12 `call-native` — §06.14

```
[[(call-native NAME F ARGS)]]_θ = λ s.
  let rs = F(ARGS, θ, s) in
  ⊎_{(r_i, θ_i, s_i) ∈ rs}  [[r_i]]_{θ_i} s_i
```

The grounded executable `F` is modelled as an opaque function

```
F : [D_Atom] × D_Binding × D_State
  → MultiSet(D_Atom × D_Binding × D_State)
```

satisfying the §18.4.4 contract. The result re-enters evaluation
(`[[r_i]]` is applied to each returned atom) so that the kernel
can continue.

### G.3.13 `return` (as standalone data) — §06.10 terminal

`(return r)` outside a `function` body is data; see §G.3.7.

### G.3.14 Non-kernel op (data) — §06.3.4

```
[[a]]_θ = λ s. return_M (apply(θ, a)) s
         when a is not an embedded kernel op (§06.3.6)
```

### G.3.15 Special atoms

`Empty`, `NotReducible`, `()`, and `(Error …)` are data values
(§06.2.1); the `Empty`-pruning behaviour is at the top-level
lifting (§G.4), and inside `collapse-bind` per §G.3.8.

## G.4 Top-level lifting `[[·]]_top` [I]

For programs, results are observed at the **top level** after
filtering `Empty`:

```
[[a]]_top := λ s.
  let W = [[a]]_∅ s in     — the initial bindings is empty
  if W = ⊥ then ⊥
  else
    {{ (v, s') | (v, s') ∈ W, v ≠ Empty }}     — §06.3.5
```

This matches the finished-list extraction in §06's small-step
semantics. The observable output of a program is the multiset of
first components of `[[a]]_top(s_initial)`, where `s_initial` has an
empty heap, empty output, fresh = 1, and `cur` pointing at the
top module's space.

## G.5 Adequacy theorem [I, property]

### Theorem G.5.1 (Adequacy — kernel level)

**[I, scope clarified in spec-3.0]** This theorem states adequacy
between Appendix G's denotations and the §06 kernel SOS. With the
spec-3.0 introduction of §07 as a formal SOS layer above §06,
adequacy at the §07 (top-level) layer is a separate claim addressed
in §G.5.3.

For any closed atom `a` (free variables absent or pre-substituted)
and any initial state `s₀`:

**(a) Result-set agreement.** If evaluation of `a` terminates under
§06 with finished configuration `⟨ε, F, Σ', μ'⟩`, then

```
[[a]]_top s₀  ≡α,ms  {{ (f, s_f) | f ∈ F, s_f observes the side-effect
                                   stream emitted at f's finish }}
```

where `≡α,ms` is multiset equality modulo α (§19.3).

**(b) Divergence agreement.** If operational evaluation of `a` has
no terminating trace, then `[[a]]_top s₀ = ⊥`.

**(c) Side-effect stream agreement.** The `out` components of the
states in `[[a]]_top s₀` are observationally equivalent to the
side-effect stream emitted along any small-step trace producing the
matching finished atoms (per §19.1.3 under sub-profile ST).

### Proof sketch

By structural induction on `→` derivations of §06.

**Base cases.**

- `E-DATA` (§06.3.4): `[[a]]_θ = return_M (apply(θ, a))` matches the
  operational "no step possible, atom finishes" rule.
- `E-EMPTY-DROP` (§06.3.5): post-filtering in `[[·]]_top` removes
  `Empty` elements, matching the operational drop.
- `E-FRAME-RET`, `E-FRAME-RET-TOP` (§06.3.2): consumed by the
  `bind_M` in the scheduling kernel op (`chain_ret` ↔ §G.3.3,
  `function_ret` ↔ §G.3.7, `collapse_bind_ret` ↔ §G.3.8).

**Inductive cases (one per kernel op).**

- `eval` (§06.4.1–.4.6): case-analyse on `a'`. Each operational rule
  corresponds to exactly one clause of §G.3.1; `E-EVAL-GND-OK`'s
  "spawn one alternative per `(result, bindings)` pair" matches the
  multiset over the result iterator.
- `chain` (§06.6): `E-CHAIN-START; …; E-CHAIN-SUBST-DONE` is the
  macro-step whose denotation is `bind_M ([[A]]_θ) (λ(v, θ'). …)`.
- `unify` (§06.7): each matching Θ element produces one denotational
  branch; Θ = ε falls through to `[[e]]_θ`.
- `cons-atom`, `decons-atom`: single-step, pure; denotation matches
  structurally.
- `function` (§06.10): the fixed-point `fix_M` aligns with operational
  looping; `E-FUN-RETURN` fires when the `(return v)` pattern matches;
  `E-FUN-NO-RETURN` fires when neither pattern matches; non-termination
  manifests as `⊥` in `fix_M`'s image.
- `collapse-bind` + `superpose-bind` (§06.11, §06.12): composition
  identity §06.12.3 is directly equational in §G.3.9 ∘ §G.3.8.
- `metta`, `call-native`, `context-space`: pure forwarding to §07.2
  (for `metta`) or to opaque host functions (§18).

**Key lemmas (proof sketches only; full mechanisation in §D.7).**

- **L1 (Confluence).** The monadic denotation is well-defined
  regardless of the operational scheduling order. *Denotational
  witness:* list-monad associativity.
- **L2 (Substitution).** `[[apply(θ, a)]]_∅ = [[a]]_θ` for closed θ.
  *Denotational witness:* bind_M's associativity + the env/binding
  unfolding.
- **L3 (Freshness preservation).** Incrementing `fresh` does not
  invalidate prior atoms. *Denotational witness:* `get_fresh`'s
  state update preserves `D_Atom` well-formedness.
- **L4 (Loop-free preservation).** Bindings produced by the semantic
  function satisfy `¬ has_loops`. *Denotational witness:* `Θ` filter
  in §G.3.1 `E-EVAL-QUERY` and §G.3.4 `unify`.
- **L5 (Side-effect stream append-only).** `s.out` only grows.
  *Denotational witness:* every monadic operation either preserves
  `out` or appends.

**Fidelity scope.** The theorem is stated for **sub-profile ST**
(§21.2). Concurrent schedules (MT sub-profiles) require a resumption
monad; a denotational treatment is future work (§G.8).

### G.5.2 Corollaries

- **Determinism-modulo-permutation (§D.1).** Immediate from multiset
  equality in §G.5.1(a).
- **Plan-order independence (§D.2).** Immediate from the list-monad
  representation (which has no intrinsic order; operational scheduling
  is a refinement).
- **Terminating programs have non-⊥ denotations.** Contrapositive of
  §G.5.1(b).

### G.5.3 The superpose/collapse identity

**Theorem.** For every closed atom `a`,

```
[[(superpose-bind (collapse-bind a))]]_θ  =  [[a]]_θ
```

*Proof sketch.* Direct equational manipulation: §G.3.8 wraps `[[a]]`'s
alternatives into an expression of `(r, θ)` pairs; §G.3.9 unwraps
exactly the same expression back into alternatives. The wrapping and
unwrapping are inverse operations on the multiset of alternatives.
Empty-pruning in `collapse-bind` is compensated by non-production of
empty branches in `superpose-bind` (since `zero_M` is the identity
for `plus_M`).

### G.5.4 Adequacy at the §07 top-level layer [I, sketch, spec-3.0]

Theorem G.5.1 (Adequacy) is stated at the §06 kernel level: it
relates Appendix G's monadic denotations to §06's small-step
operational semantics. With spec-3.0's introduction of §07 as a
formal SOS layer above §06, an analogous adequacy claim at the §07
layer is meaningful but **not formally proven in this version of
the spec**.

**Informal statement.** For any input atom `a`, expected type `T`,
space `Σ`, and module context `μ`,

```
[[a]]_top_07 (T, Σ, μ)  ≡α,ms
  R_final, where  C^top_init(a, T, Σ, μ)  →ᵗ*  ⟨ done, T, Σ', μ', R_final ⟩
```

i.e., the §07 top-level multistep produces a result multiset that
agrees with a denotation `[[·]]_top_07` defined by mutual recursion
over the §07 SOS rules.

**Sketch.** The §07 rules (M-METTA-*, M-EXPR-*, M-FUNC-*,
M-CAST-*, M-CALL-*, M-CHECK-*) decompose into either:
1. Top-level dispatch (no kernel work), where the denotation is
   directly composed from sub-call denotations.
2. The bridge rule M-METTA-INVOKE-KERNEL (§7.12), which delegates
   to a kernel multistep. Per Theorem G.5.1, the kernel multistep
   agrees with the §06 denotation; therefore the §07 dispatch
   composing on top inherits adequacy.

**Status.** This sketch is informative; a formal mechanised proof
is targeted for spec-3.1 alongside the type-soundness theorem
(§D.5). The reason for deferral: a §07-level denotation
`[[·]]_top_07` distinct from `[[·]]_top` (the §06-level denotation
of §G.4) needs to be defined first, and the resulting two-level
adequacy proof is large enough to warrant its own workstream. Per
the spec-3.0 author constraint "no `Admitted`", this is left as a
prose sketch rather than mechanised with placeholder proofs.

## G.6 Mechanisation hints [I, mechanisation-target]

The denotational definitions above translate cleanly to Rocq/Coq:

```coq
(* §G.2.1 - §G.2.2 *)
Inductive atom : Type :=
  | ASym : string → atom
  | AVar : string → nat → atom              (* name × ID, §03.3 *)
  | AExpr : list atom → atom
  | AGrd : groundedPayload → atom.

(* §G.2.3 *)
Inductive binding : Type := ...              (* union-find + value map *)
Definition bindingsSet := list binding.      (* multiset as list-modulo-perm *)

(* §G.2.9 *)
Record state : Type := mkState {
  heap  : spaceID → option space;
  out   : list event;
  fresh : nat;
  cur   : spaceID;
  mu    : moduleCtx
}.

(* §G.2.11 - §G.2.12 *)
Definition M (A : Type) : Type := state → list (A * state).

Definition retM {A} (x : A) : M A := fun s => [(x, s)].

Definition bindM {A B} (m : M A) (k : A → M B) : M B :=
  fun s => flat_map (fun p => k (fst p) (snd p)) (m s).

(* §G.3.3 *)
Fixpoint denote_chain (a : atom) (x : atom) (b : atom) (θ : binding)
  : M atom :=
  bindM (denote a θ) (fun v => denote (apply (addBinding θ x v) b)
                                       (addBinding θ x v)).

(* §G.3.7 — non-termination via CoFixpoint or fuel-indexed Fixpoint *)

CoFixpoint denote_function (body : atom) (θ : binding) : M atom :=
  bindM (denote body θ)
        (fun r => match r with
                  | AExpr [ASym "return"; v] => retM v
                  | _ when is_embedded r     => denote_function r θ
                  | _                        => retM (errorNoReturn r)
                  end).

(* Alternatively, fuel-indexed for extraction *)
Fixpoint denote_function_fuel (body : atom) (θ : binding) (fuel : nat)
  : option atom :=
  match fuel with
  | O => None
  | S f' =>
      match denote body θ with
      | …
      end
  end.
```

Every §G.3.x equation has one corresponding `Definition`,
`Fixpoint`, or `CoFixpoint` declaration. `function` may diverge
(§06.18) so its Rocq rendering is EITHER a `CoFixpoint` (for the
true semantics) OR a fuel-indexed `Fixpoint` returning `option
atom` (for the extractable interpreter). Both are useful; the
`CoFixpoint` form supports the statement of the adequacy theorem
G.5.1, while the fuel-indexed form supports execution.

**Rationale (powerdomains vs list monad).** MeTTa's non-determinism
is finitely-branching (§04.5, §06.4), so the list monad suffices for
closed programs. A Plotkin or Smyth powerdomain is needed only if
infinitary branching or a finer treatment of divergence is required.
The adequacy theorem is stated in the list-monad form and is a
complete informative result under ST; a powerdomain-based
strengthening for MT and for more nuanced termination analysis is
future work (§G.8).

## G.7 CPS reformulation [I]

An equivalent continuation-passing formulation:

```
[[·]]_k : D_Atom × D_Binding × (D_Atom × D_State → D_ResultSet⊥)
       → D_ResultSet⊥
```

where the continuation `k` receives each produced (atom, state) pair
and returns a result set. The standard CPS transform converts every
§G.3.x equation to its `[[·]]_k` form by threading an explicit
continuation. The transformation is mechanical and preserves the
adequacy theorem. CPS is preferable for direct mechanisation in
Coq's `Definition … : Type := …` style without `CoFixpoint`; the
direct-style form is preferred here for readability.

## G.8 Future work [I]

1. **Concurrent schedules.** A denotational account of §21 under
   MT sub-profiles requires a resumption monad or equivalent
   coalgebraic structure. The list-state monad used here is
   insufficient because it cannot represent the happens-before
   partial order of §21.7.
2. **Powerdomain refinement.** Replace the list monad with a
   Plotkin powerdomain for a finer analysis of infinitary
   branching and weak-head-bottom cases.
3. **Stronger type soundness.** A denotational proof of the
   subject-reduction theorem for §08's bidirectional system,
   currently only sketched in §D.5.
4. **Mechanisation.** Full Rocq/Coq formalisation of §G.2–§G.5
   targeting §D.7. The equations in §G.3 are designed to map
   directly to Rocq definitions.
5. **DAS denotation.** Extend §G.3.12's opaque-grounded-function
   treatment to cover the weakened rule EVENTUAL-L-SPACE (§21.3.1)
   via a replica-indexed state.
