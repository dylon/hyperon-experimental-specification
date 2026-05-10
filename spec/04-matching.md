# §04 — Matching, Bindings, and Unification

★ This section specifies the matching relation and the Bindings structure
on which nearly every other section relies. It is written so that every
judgment can be mechanised directly in Rocq as an `Inductive` relation.

## 4.1 Overview [N]

MeTTa matching is a two-sided unification: given two atoms `a` and `b`
(the "left" and "right"), produce the **set** of variable bindings
under which `a` and `b` become structurally equal (modulo resolution of
bindings). The relation is denoted

```
a ≈ b ⊣ θ
```

"`a` matches `b` producing bindings `θ`".

Because grounded atoms may have custom matching procedures (§03.6.2, §18),
the result is a **set** (more precisely, a multi-set) of bindings:

```
match(a, b)  =  ⟦ θ₁, θ₂, … ⟧      (a BindingsSet)
```

The set has zero elements iff `a` and `b` do not match at all; one element
in the pure (non-custom) case; multiple elements when custom matching
procedures yield multiple alternatives.

### 4.1.1 Custom-matcher protocol and asymmetry [N]

**Custom-matcher signature.** A grounded atom `a` MAY expose a custom
matcher. The custom matcher is a function

```
custom_match : GroundedAtom × Atom → BindingsSet
```

Hosted in HE as the `CustomMatch` trait (`hyperon-atom/src/lib.rs`
`trait CustomMatch { fn match_(&self, other: &Atom) -> MatchResultIter; }`).
The presence of a custom matcher on a grounded atom is detected by
`a.as_match().is_some()`; absence (`None`) means the atom falls
through to the default (structural-equality) rules.

**Dispatch rule [N].** When matching two atoms `a ≈ b`:

1. If `a` is a grounded atom with `a.as_match() = Some(m_a)`, the
   match reduces to `m_a.match_(b)`. (Rule M-GND-CUSTOM-LEFT.)
2. Otherwise, if `b` is a grounded atom with `b.as_match() = Some(m_b)`,
   the match reduces to `m_b.match_(a)`. (Rule M-GND-CUSTOM-RIGHT.)
3. Otherwise, the default matching rules apply (§4.3).

The left-first dispatch is **observable**: tests MAY assume it when
they intentionally exercise this asymmetry (e.g., when only the
left-side matcher has side-effect-free handling for a specific
partner type).

**Asymmetry consequence.** Because step 1 short-circuits before
step 2, it is permissible that

```
match(a, b)  ≠  match(b, a)
```

whenever at least one side has a custom matcher. Custom-matcher
authors SHOULD implement symmetric behaviour by delegating to the
opposite side when appropriate; the kernel does not do this
automatically.

**Determinism clause [N].** For a single MeTTa program execution,
`m.match_(b₁)` and `m.match_(b₂)` MUST return the same `BindingsSet`
(as a multi-set modulo α; §4.5.3) whenever the inputs are equivalent
under the following rule:

- **[N] Equivalence of inputs.** Two pairs of inputs
  `(m₁, b₁)` and `(m₂, b₂)` are *equivalent for determinism* iff
  `m₁` and `m₂` are structurally equal (§3.8, `eq` on the grounded
  atom including its full sub-atom structure) AND `b₁ ≡α b₂`
  (α-equivalent per §4.8.2 — names and ID-bijections permitted on
  free variables).
- **[N]** "Structurally equal" on the receiver is strict: two
  grounded-atom handles are structurally equal iff their underlying
  host values are `eq_gnd`-equal (§3.6) AND their free-variable sets
  coincide modulo α.
- **[N]** Matchers keyed on variable IDs (e.g., a matcher that
  branches on `y.id == 42`) are NOT conforming, because such a
  matcher produces different BindingsSets on α-variants of its
  argument. HE's `make_variables_unique` step before kernel dispatch
  (§03.3, §6.3.1) ensures no HE-written matcher is exposed to
  raw user IDs; alternative implementations MUST take equivalent
  precautions.

Implementations SHOULD also make the determinism property hold across
executions to support bisimilarity (§19); nondeterministic custom
matchers (e.g., those that consult a PRNG without a fixed seed) do
NOT conform.

**Rationale [I].** Without an explicit equivalence rule, a conforming
matcher could depend on variable IDs, file handles, or other
reference-identity details that differ between executions or between
α-variants of an input. The α-equivalence rule for the partner and
strict structural equality on the receiver together match HE's
practice: the receiver is a closed grounded value whose sub-structure
is inspectable; the partner is a kernel-side atom that may carry
freshly-renamed variables.

**Mechanizable enforcement note [N, V6/HE-AUDIT-012].** The determinism property is mechanizable as a Coq predicate `matcher_deterministic : (atom -> atom -> BindingsSet) -> Prop` defined as:
```
matcher_deterministic f := forall m b1 b2,
  alpha_equiv b1 b2 ->
  bindings_set_equiv (f m b1) (f m b2).
```
A conforming custom matcher type-checks against this predicate; HE 0.2.10 does not statically enforce it (see `hyperon-atom/src/matcher.rs:1126-1131`), but `mechanization/Verify.v` carries this predicate as a hypothesis on bisim claims involving custom matchers (V8). Programs that rely on a non-conforming custom matcher are out of bisim scope.

Tests that depend on this asymmetry are valid and must be treated as
observable (§4.10.1 details the implications).

## 4.2 Bindings [N]

### 4.2.1 Abstract form

A **Bindings** value `θ` is a pair of relations over variable atoms:

1. **Value assignment** `x ↦ v`: the variable `x` is bound to the atom `v`.
2. **Variable equality** `x ∼ y`: the variables `x` and `y` are in the
   same equivalence class.

The equivalence classes partition `dom(θ)` (the set of variables
mentioned by `θ`). Each equivalence class has at most one value; all
variables in the class share that value.

Bindings are rendered for this spec as a comma-separated set enclosed in
braces:

```
θ = { $a ↦ A, $b ↦ foo($a), $c ∼ $b }
```

meaning `$a` is bound to atom `A`, `$b` is bound to atom `foo($a)`, and
`$c` is equated with `$b` (so `$c` resolves to `foo($a)`, which resolves
further to `foo(A)`).

### 4.2.2 Normal form and invariants [N]

A Bindings value MUST satisfy the following invariants:

- **I1 (equivalence).** Equality classes are reflexive, symmetric,
  transitive. The relation `∼` is maintained as union-find.
- **I2 (at most one value per class).** If two variables `x, y` are in
  the same equivalence class after `add_var_binding` or `merge`, the
  class carries at most one value. If two independently-derived
  bindings record `x ↦ v₁` and `y ↦ v₂` and `x ∼ y` becomes true
  during merge, the merge MUST establish `eq(v₁, v₂)` (structural
  equality of the resolved atoms). If `eq(v₁, v₂)` does not hold, the
  merge falls into rule A-VE-CLASS-MERGE-VALUES (§4.4.2), which
  attempts the match `v₁ ≈ v₂`; that match may itself yield multiple
  Bindings (a split) or none (inconsistent). The invariant is
  enforced *after* merging: every surviving binding's class has at
  most one value, and that value is unique up to structural equality
  under the resolved substitution. Note: this is **structural
  equality (`eq`)**, not matching — two values `v₁ ≠ v₂` that happen
  to match under some bindings do NOT satisfy I2 directly; they
  trigger the match-then-merge recursion of A-VE-CLASS-MERGE-VALUES.
- **I3 (acyclicity of resolution).** For every variable `x ∈ dom(θ)`,
  the resolution chain terminates. `has_loops(θ)` is true if any variable
  has a non-terminating chain; such bindings are **invalid** (§4.6) and
  are filtered out by the match and merge operations.

### 4.2.3 Operations on Bindings [N]

The following operations constitute the Bindings API used throughout the
spec.

- `empty : Bindings` — the bindings with no entries; `dom(empty) = ∅`.
- `resolve : Bindings × Variable → Option Atom`
  Returns `Some(v)` where `v` is the atom value of `x`'s equivalence
  class with all transitively-referenced variables resolved; `None` if
  `x` has no value (possibly because its class has no bound value, or
  because `has_loops`). §4.6.
- `apply : Bindings × Atom → Atom` (written `θ · a`)
  Recursively replaces free variables in `a` by their `resolve` value,
  or leaves them unbound if `resolve` returns `None`. §3.11.
- `add_var_binding : Bindings × Variable × Atom → BindingsSet`
  Extends `θ` with `x ↦ v`; may produce 0, 1, or multiple result
  bindings (§4.4).
- `add_var_equality : Bindings × Variable × Variable → BindingsSet`
  Equates `x` and `y`; may merge equivalence classes (§4.4).
- `merge : Bindings × Bindings → BindingsSet` (written `θ₁ ⊕ θ₂`)
  Combines the two bindings into one or more consistent bindings; 0
  results means the two bindings are inconsistent; ≥2 results happen
  iff one of the component operations produces a split (§4.5).
- `narrow_vars : Bindings × Set Variable → Bindings`
  Retains only the bindings whose variables (and their dependencies)
  are in the given set. §4.7.
- `has_loops : Bindings → Bool`
  True iff some variable has a cyclic resolution chain.

## 4.3 The matching relation `≈` [N]

The matching relation is defined inductively on the *kinds* (§03.7) of
its two arguments. For clarity, meta-types are written `MT(a) = …`.

### 4.3.1 Rules [N]

We state the rules as an `Inductive` relation `≈ ⊆ Atom × Atom × Bindings`.
Each rule has the form:

```
  premises
 ─────────── (RULE-NAME)
  a ≈ b ⊣ θ
```

The **rules cover all (MT(a), MT(b)) pairs**.

#### Symbol–Symbol

```
                s = s' (as strings)
───────────────────────────────────────────  (M-SYM-SYM-EQ)
      Symbol(s) ≈ Symbol(s') ⊣ empty

              s ≠ s' (as strings)
───────────────────────────────────────────  (M-SYM-SYM-NEQ) [failure]
   no θ exists such that Symbol(s) ≈ Symbol(s') ⊣ θ
```

(M-SYM-SYM-NEQ is a *failure* rule; no rule derives a match and the
result set is empty.)

#### Variable–Variable

```
                x ≠ y (as variable atoms)
 ───────────────────────────────────────────────────── (M-VAR-VAR-DISTINCT)
       Variable(x) ≈ Variable(y) ⊣ { x ∼ y }

                       x = y
 ───────────────────────────────────────────────────── (M-VAR-VAR-SAME)
           Variable(x) ≈ Variable(x) ⊣ empty
```

Equality `x = y` is by name *and* ID. Two distinct variables (even with
the same name but different IDs) produce a variable-equality binding.

#### Variable–Non-variable and Non-variable–Variable

```
               MT(b) ≠ Variable
 ───────────────────────────────────────────────────── (M-VAR-ATOM)
           Variable(x) ≈ b ⊣ { x ↦ b }

               MT(a) ≠ Variable
 ───────────────────────────────────────────────────── (M-ATOM-VAR)
              a ≈ Variable(y) ⊣ { y ↦ a }
```

Variables bind to arbitrary atoms on the opposite side.

#### Expression–Expression (same arity)

```
    |children(e₁)| = |children(e₂)| = n
    ∀i ∈ [1..n].  children(e₁)[i] ≈ children(e₂)[i] ⊣ θᵢ
                  θ_result  ∈  θ₁ ⊕ θ₂ ⊕ … ⊕ θₙ
 ─────────────────────────────────────────────────────────── (M-EXPR-EXPR)
            Expression(e₁) ≈ Expression(e₂) ⊣ θ_result
```

The premise `θ_result ∈ θ₁ ⊕ θ₂ ⊕ … ⊕ θₙ` reads: `θ_result` is *any*
element of the BindingsSet produced by the left-associative fold of
the merge judgment (§4.4.3) over `θ₁, …, θₙ`. Each pairwise sub-match's
bindings are merged pairwise; any merge-produced split yields a
corresponding split in the final set. Cardinality of the final set
equals the product of split-branch counts at each merge step.

#### Expression–Expression (different arity)

```
   |children(e₁)| ≠ |children(e₂)|
 ───────────────────────────────────────────────────── (M-EXPR-EXPR-LEN-DIFF) [failure]
    no θ exists such that e₁ ≈ e₂ ⊣ θ
```

#### Grounded with custom matcher (left side)

```
       MT(a) = Grounded  ∧  a has_custom_match
                θ ∈ custom_match(a, b)
 ───────────────────────────────────────────────────── (M-GND-CUSTOM-LEFT)
                    a ≈ b ⊣ θ
```

`custom_match(a, b)` returns a BindingsSet; each element of the set
yields a derivation via this rule. The set may be empty, singleton, or
multi-valued.

#### Grounded with custom matcher (right side)

```
      MT(b) = Grounded  ∧  b has_custom_match  ∧  ¬ (MT(a) = Grounded  ∧  a has_custom_match)
                 θ ∈ custom_match(b, a)
 ───────────────────────────────────────────────────── (M-GND-CUSTOM-RIGHT)
                    a ≈ b ⊣ θ
```

The right-side custom matcher is consulted only if the left side is not
custom. This asymmetry mirrors HE's implementation.

#### Grounded–Grounded (no custom matcher on either side)

```
       MT(a) = MT(b) = Grounded
       ¬ a has_custom_match  ∧  ¬ b has_custom_match
                    eq_gnd(a, b) = True
 ───────────────────────────────────────────────────── (M-GND-GND-EQ)
                    a ≈ b ⊣ empty

       MT(a) = MT(b) = Grounded
       ¬ a has_custom_match  ∧  ¬ b has_custom_match
                    eq_gnd(a, b) = False
 ───────────────────────────────────────────────────── (M-GND-GND-NEQ) [failure]
```

#### Mismatched kinds (no variable or custom grounded involved)

```
     MT(a) ∉ {Variable, Grounded_with_custom}
     MT(b) ∉ {Variable, Grounded_with_custom}
     MT(a) ≠ MT(b)  OR  (MT(a) = MT(b) = Expression and rule M-EXPR-EXPR-LEN-DIFF applies)
 ───────────────────────────────────────────────────── (M-KIND-MISMATCH) [failure]
```

### 4.3.2 Coverage [N]

The above rules are **exhaustive** over the 4 × 4 = 16 (MT(a), MT(b))
pairs:

| MT(a)      | MT(b)      | Governing rules                             |
|------------|------------|---------------------------------------------|
| Symbol     | Symbol     | M-SYM-SYM-EQ / M-SYM-SYM-NEQ                |
| Symbol     | Variable   | M-ATOM-VAR                                  |
| Symbol     | Expression | M-KIND-MISMATCH                             |
| Symbol     | Grounded   | M-GND-CUSTOM-RIGHT or M-KIND-MISMATCH       |
| Variable   | Symbol     | M-VAR-ATOM                                  |
| Variable   | Variable   | M-VAR-VAR-SAME / M-VAR-VAR-DISTINCT         |
| Variable   | Expression | M-VAR-ATOM                                  |
| Variable   | Grounded   | M-VAR-ATOM                                  |
| Expression | Symbol     | M-KIND-MISMATCH                             |
| Expression | Variable   | M-ATOM-VAR                                  |
| Expression | Expression | M-EXPR-EXPR / M-EXPR-EXPR-LEN-DIFF          |
| Expression | Grounded   | M-GND-CUSTOM-RIGHT or M-KIND-MISMATCH       |
| Grounded   | Symbol     | M-GND-CUSTOM-LEFT or M-KIND-MISMATCH        |
| Grounded   | Variable   | M-VAR-ATOM                                  |
| Grounded   | Expression | M-GND-CUSTOM-LEFT or M-KIND-MISMATCH        |
| Grounded   | Grounded   | M-GND-CUSTOM-LEFT/RIGHT or M-GND-GND-EQ/NEQ |

### 4.3.3 Non-deterministic custom grounded matching [N]

For M-GND-CUSTOM-LEFT and M-GND-CUSTOM-RIGHT, the underlying
`custom_match` may return multiple `Bindings`. Each element of the
returned set yields an independent derivation.

A custom matcher MUST obey:

- **Well-typed.** Returns a BindingsSet. Empty set signals "no match".
- **Determinism.** Given equivalent inputs — where "equivalent"
  means `eq_gnd`-equal receiver AND α-equivalent partner (§4.1.1
  determinism clause) — the returned BindingsSet MUST be identical
  as a multi-set modulo α across calls within a single program
  execution. Implementations SHOULD also make this property hold
  across executions to support bisimilarity.
- **Symmetric-by-convention.** If the custom matcher implementation
  could receive its atom on either side, it SHOULD treat the argument
  positions symmetrically. M-GND-CUSTOM-LEFT / M-GND-CUSTOM-RIGHT only
  differ in which side's matcher is consulted; the set they produce
  should ideally be the same.

## 4.4 Bindings extension operations [N]

### 4.4.1 `add_var_binding θ x v ⇒ Θ` [N]

Extends bindings `θ` with the pair `x ↦ v`, producing a BindingsSet
(possibly singleton, possibly split, possibly empty).

```
                    x ∉ dom(θ)
 ───────────────────────────────────────────── (A-VB-FRESH)
     add_var_binding θ x v ⇒ ⟦ θ ∪ { x ↦ v } ⟧

            θ.resolve(x) = Some(v)
 ───────────────────────────────────────────── (A-VB-SAME-VALUE)
     add_var_binding θ x v ⇒ ⟦ θ ⟧

         θ.resolve(x) = Some(v')   v' ≠ v
                 v' ≈ v ⊣ θ''
            θ ⊕ θ'' ⇒ Θ
 ───────────────────────────────────────────── (A-VB-RE-MATCH)
          add_var_binding θ x v ⇒ Θ

         θ.resolve(x) = Some(v')   v' ≠ v
         no θ'' exists such that v' ≈ v ⊣ θ''
 ───────────────────────────────────────────── (A-VB-INCOMPATIBLE) [empty]
          add_var_binding θ x v ⇒ ⟦ ⟧
```

### 4.4.2 `add_var_equality θ x y ⇒ Θ` [N]

```
         x ∉ dom(θ)   y ∉ dom(θ)
 ───────────────────────────────────────────── (A-VE-BOTH-FRESH)
    add_var_equality θ x y ⇒ ⟦ θ ∪ { x ∼ y } ⟧

         x ∈ dom(θ)   y ∉ dom(θ)
  θ' = θ ∪ {y added to x's equivalence class}
 ───────────────────────────────────────────── (A-VE-LEFT-KNOWN)
    add_var_equality θ x y ⇒ ⟦ θ' ⟧

         x ∉ dom(θ)   y ∈ dom(θ)
  θ' = θ ∪ {x added to y's equivalence class}
 ───────────────────────────────────────────── (A-VE-RIGHT-KNOWN)
    add_var_equality θ x y ⇒ ⟦ θ' ⟧

     x, y ∈ dom(θ) in same equivalence class
 ───────────────────────────────────────────── (A-VE-ALREADY-EQUAL)
       add_var_equality θ x y ⇒ ⟦ θ ⟧

   x, y ∈ dom(θ) in different classes
   class(x).value = v_x ≠ None
   class(y).value = v_y ≠ None
   v_x ≈ v_y ⊣ θ''
   θ ⊕ θ'' with classes merged ⇒ Θ
 ───────────────────────────────────────────── (A-VE-CLASS-MERGE-VALUES)
      add_var_equality θ x y ⇒ Θ

   x, y ∈ dom(θ) in different classes
   class(x).value = None  OR  class(y).value = None
   θ' = θ with x's and y's classes merged
        (the one with the value, if any, becomes the class value)
 ───────────────────────────────────────────── (A-VE-CLASS-MERGE-ONE-VAL)
      add_var_equality θ x y ⇒ ⟦ θ' ⟧

   x, y ∈ dom(θ) in different classes
   class(x).value = v_x   class(y).value = v_y
   no θ'' such that v_x ≈ v_y ⊣ θ''
 ───────────────────────────────────────────── (A-VE-CLASS-MERGE-INCOMPAT) [empty]
      add_var_equality θ x y ⇒ ⟦ ⟧
```

### 4.4.3 `θ₁ ⊕ θ₂ ⇒ Θ` (merge) [N]

Merging two Bindings is defined by iterating the entries of `θ₂` and
applying them to `θ₁`:

```
θ ⊕ empty ⇒ ⟦ θ ⟧
(θ ⊕ θ') where θ' has (x ↦ v) as an entry
   =  flat_map (λ θ''. θ'' add_var_binding x v ⇒ Θ) (θ ⊕ (θ' − {x ↦ v}))

(θ ⊕ θ') where θ' has (x ∼ y) as an entry
   =  flat_map (λ θ''. θ'' add_var_equality x y ⇒ Θ) (θ ⊕ (θ' − {x ∼ y}))
```

Every entry is processed; the result is the flat-map of all
alternatives produced by extension-operations.

**Convergence [N].** Merge terminates because each recursion step
reduces the number of un-merged entries in `θ'`.

### 4.4.4 Loop filtering [N]

After every extension or merge, bindings with `has_loops` are **dropped**
from the BindingsSet:

```
final_Θ = ⟦ θ ∈ Θ_raw | ¬ has_loops(θ) ⟧
```

The match relation `≈` on the interpretation level thus never surfaces
looped bindings; §06.4 makes this explicit in the `eval` rule.

## 4.5 BindingsSet [N]

A **BindingsSet** is a multi-set of Bindings values. It is the return type
of `match`, `merge`, `add_var_binding`, and `add_var_equality`.

### 4.5.1 Operations on BindingsSet [N]

- `empty : BindingsSet` — zero-element multi-set.
- `singleton(θ) : BindingsSet` — one-element multi-set.
- `extend : BindingsSet × BindingsSet → BindingsSet` — multi-set union.
- `map : BindingsSet × (Bindings → Bindings) → BindingsSet`
- `flat_map : BindingsSet × (Bindings → BindingsSet) → BindingsSet`
- `filter : BindingsSet × (Bindings → Bool) → BindingsSet`

### 4.5.2 Observational equivalence of BindingsSet [N]

Two BindingsSet values `Θ₁` and `Θ₂` are observationally equivalent iff:

- They have the same cardinality.
- There is a bijection between their elements that pairs each element
  with an α-equivalent element having the same applied-resolution on
  the set of free variables of some relevant atom.

In other words, order is not observable, but multiplicity is, and
variable IDs inside bindings are quotiented by α.

### 4.5.3 Multi-set contract [N]

`BindingsSet` is a **multi-set**, not a set. The following normative
rules govern its semantics:

- **Multiplicity preservation.** Implementations MUST preserve the
  number of distinct derivations of a given binding. If two
  independent derivations produce the same binding (modulo α), the
  BindingsSet MUST contain two copies. This multiplicity is
  observable through `collapse-bind` (§06.11) and through
  non-deterministic evaluation of `superpose` / space queries.
- **Permitted deduplication.** Implementations MAY internally
  deduplicate bindings that are **structurally identical** (not just
  α-equivalent) ONLY when the duplication is a pure optimisation
  artifact and not the result of multiple independent derivations.
  For example, an implementation MAY skip re-deriving a binding it
  has already cached for the same subproblem, provided it preserves
  the multi-set count determined by the derivation rules.
- **Prohibited deduplication.** Implementations MUST NOT deduplicate
  bindings based on matching equivalence, structural-equivalence
  modulo bindings, or any other relation stronger than "identical
  after resolution, modulo α". Two bindings that produce the same
  observable result but differ in internal variable structure are
  distinct elements of the multi-set.
- **Order.** The order of elements within a BindingsSet is
  **implementation-defined** and NOT observable through any language
  construct other than `collapse-bind`. Conforming implementations
  MAY reorder elements freely; conformance tests that depend on
  ordering MUST mark themselves with `order_significant: false` (see
  §20).
- **Cardinality.** The size of a BindingsSet is observable via
  `size-atom` after `collapse-bind`. Thus implementations that change
  cardinality (e.g., by silently deduping independent derivations)
  do NOT conform.

## 4.5a Free variables of atoms [N]

Several operations in this specification — `has_loops` (§4.6),
`narrow_vars` (§4.7), `apply_bindings_to_atom_and_retain` (§4.7a),
`find_deps` in narrow_vars' dependency closure, and the `vars` set
updates in the kernel (§6.6.2a) — iterate over the **free variables**
of an atom. This section gives the normative definition.

### 4.5a.1 Definition [N]

The **free-variable** function `fv : Atom → Set<Variable>` is
defined recursively over the atom kinds (§03):

```
fv : Atom → Set<Variable>

fv(Symbol s)                = ∅
fv(Variable x)              = { x }
fv(Expression (a₁ a₂ … aₙ)) = fv(a₁) ∪ fv(a₂) ∪ … ∪ fv(aₙ)
fv(Grounded g)              = fv_gnd(g)
```

### 4.5a.2 Grounded atoms: `fv_gnd` [N]

The **grounded free-variable** function `fv_gnd : Grounded → Set<Variable>`
is defined by the grounded type via an iterator over its variable
sub-atoms:

```
fv_gnd(g) = { x : x is a Variable yielded by g.iter_variables() }
```

where `iter_variables()` is the grounded type's implementation of the
Rust trait method of the same name (HE `hyperon-atom/src/lib.rs`,
method `iter_variables` on trait `Grounded`).

**Per-type normative rules [N]:**

- **AutoGrounded (§3.6.1).** Atoms produced by the default-derivation
  path for primitive host types (Integer, Float, Bool, String,
  `std::process::*` handles, etc.) have no variable sub-atoms:
  `fv_gnd(g) = ∅` for every AutoGrounded `g`.

- **CustomGrounded with no variable payload.** Grounded types that
  do not carry variable atoms (e.g., Symbol tables, regex patterns,
  opaque host-language resources) MUST implement `iter_variables`
  to yield the empty iterator, hence `fv_gnd(g) = ∅`.

- **`Bindings`-as-grounded atom.** The `Bindings` value used by
  `collapse-bind` (§6.11) when wrapped as a grounded atom carries the
  free variables of every binding value (RHS atom) plus every
  variable participating in a class edge (LHS of equivalence). HE's
  `Bindings::iter_variables`
  (`hyperon-atom/src/matcher.rs`, bindings impl) returns this union.

- **Atom-valued grounded atoms in general.** Any grounded atom
  holding atom sub-values (e.g., a functor-object-style grounded
  atom with atom arguments) MUST yield every variable atom in any
  of its atom-valued fields.

### 4.5a.3 Normative consumer rules [N]

The following operations MUST compute free variables via the above
definition, recursing into grounded atoms via `fv_gnd`:

- **[N]** `has_loops(θ)` (§4.6) checks resolution paths whose start
  set is `dom(θ)` and whose edges include variable references inside
  grounded atom values: an atom `g` with `y ∈ fv_gnd(g)` participates
  in the loop graph exactly as if `y` appeared in an Expression.

- **[N]** `narrow_vars(θ, V)` (§4.7) computes its dependency
  transitive closure (Phase 1) using `fv` on bound values, including
  `fv_gnd` on grounded values.

- **[N]** `apply_bindings_to_atom_and_retain(θ, a, V)` (§4.7a)
  iterates over free variables of the input atom including free
  variables of grounded sub-atoms; substitution and renaming target
  those as well. HE's `atom.iter_mut()` in `apply_and_retain`
  (`matcher.rs:693-745`) descends into grounded-atom interiors via
  the grounded type's `iter_mut_variables` method.

- **[N]** The `vars` set update rules in §6.3.1, §6.6.2a, and
  elsewhere MUST compute the free variables of propagated atoms
  including grounded sub-atoms.

### 4.5a.4 Bisimilarity implication [N]

An implementation that computes `fv` without recursing into grounded
atoms (i.e., treating every `Grounded g` as `fv(g) = ∅` regardless of
`g`'s actual sub-structure) is NOT conforming. Such an implementation
could retain Bindings-inside-a-collapse-bind-result references to
variables that the outer scope has dropped, producing dangling
references in the propagated atom and breaking observational
equivalence with HE.

**Rationale [I].** Without this clause, implementations would be
tempted to treat grounded atoms as fully opaque at the matcher layer
— a reasonable default for grounded atoms of primitive host types,
but incorrect for grounded atoms that themselves contain atom
sub-values. HE passes the current rule trivially because its
matcher-layer traversal uses the `iter_mut` trait method defined on
every grounded atom; alternative implementations that lack such a
traversal primitive MUST add one.

## 4.6 Loop detection `has_loops` [N]

A Bindings `θ` has loops iff there exists some variable `x` such that
resolving `x` requires visiting `x` again. Formally:

```
has_loops(θ) ⟺ ∃ x ∈ dom(θ). resolve_with_trace(θ, x, {x}) hits a
                                    variable in its trace set
```

Equivalent operational statement: `resolve(x)` encounters a variable
it has already seen during its recursive walk.

### 4.6.1 Normative pseudocode [N]

```
enum ResolveResult:
    Ok(Atom)       // resolved to a concrete value
    Unbound(Var)   // variable has no value
    Loop           // resolution encounters a cycle

fn resolve(θ: Bindings, x: Variable, visited: Set<Variable>)
    -> ResolveResult:
    if x ∈ visited:
        return Loop
    let class = equivalence_class(θ, x)
    match class.value:
        None        => Unbound(x)
        Some(v) when v is Variable y =>
            resolve(θ, y, visited ∪ {x})
        Some(v)     => Ok(apply(θ, v))   // apply-and-recurse for
                                         // variables inside v
```

`has_loops(θ)` returns `true` iff for any `x ∈ dom(θ)`, the top-level
call `resolve(θ, x, {})` (starting with empty visited set) would
transitively call itself with `x` already in its visited set.

### 4.6.2 Conforming alternatives [N]

Implementations MUST detect ALL cycles that `resolve_with_trace`
detects. Alternative algorithms that achieve the same property are
conforming, including:

- Floyd's tortoise-and-hare (two pointers at different walk speeds).
- Tarjan-style strongly-connected-component detection.
- Counting walks with a maximum depth equal to `|dom(θ)|`
  (terminate-on-exceed).

All such alternatives produce the same observable boolean result.
The property "every variable's resolution chain terminates" is
normative; the algorithm is informative.

**Source reference [I].** HE's `resolve_internal` in
`hyperon-atom/src/matcher.rs` lines 251–279 implements the
visited-set algorithm above.

## 4.7 `narrow_vars θ V ⇒ θ'` [N]

Given a Bindings `θ` and a set of variables `V`, produces the smallest
Bindings `θ'` such that:

- `dom(θ') ⊆ V ∪ transitively_referenced_by(V, θ)`.
- For every `x ∈ V`: `θ'.resolve(x) = θ.resolve(x)`.

`narrow_vars` is used at query-return time to restrict the bindings
visible to the caller (§05.3, §14.3). **Stack-frame exit uses the
distinct in-place operation `apply_bindings_to_atom_and_retain`
(§4.7a)**, which combines narrowing with substitution and
variable-renaming in a single step; `narrow_vars` is NOT used directly
at frame exit.

### 4.7.1 Normative pseudocode [N]

```
fn narrow_vars(θ: Bindings, V: Set<Variable>) -> Bindings:
    // Phase 1: compute the reachable set of variables
    // (fixed-point over transitive reference)
    let mut R = V
    loop:
        let mut R' = R
        for each binding entry (x ↦ v) in θ where x ∈ R:
            R' = R' ∪ free_variables(apply(θ, v))
        for each equivalence-class edge (x ∼ y) in θ where x ∈ R:
            R' = R' ∪ { y }
        for each equivalence-class edge (x ∼ y) in θ where y ∈ R:
            R' = R' ∪ { x }
        if R' == R: break
        R = R'
    // Phase 2: restrict θ to bindings whose variables are all in R
    let θ' = empty_bindings
    for each (x ↦ v) in θ:
        if x ∈ R AND all free variables of v are in R:
            θ'.add_var_binding(x, v)
    for each (x ∼ y) in θ:
        if x ∈ R AND y ∈ R:
            θ'.add_var_equality(x, y)
    return θ'
```

### 4.7.2 Properties [N]

- **Idempotence.** `narrow_vars(narrow_vars(θ, V), V) = narrow_vars(θ, V)`
  (up to α).
- **Restriction preservation.** For every `x ∈ V`, the resolved
  value through `narrow_vars(θ, V)` is the same as through `θ`.
- **Minimality.** `dom(narrow_vars(θ, V))` is a subset of
  `V ∪ transitively-referenced-by(V, θ)`; no extraneous variables
  are retained.

**Source reference [I].** HE's `Bindings::narrow_vars` in
`hyperon-atom/src/matcher.rs` lines 518–551.

## 4.7a `apply_bindings_to_atom_and_retain θ a V ⇒ ⟨a', θ'⟩` [N]

A **combined** narrow+substitute+rename operation, distinct from
`narrow_vars`. Used at stack-frame exit (§06.3.2) to prepare the
about-to-propagate atom `a` and bindings `θ` for the parent scope
whose active variable set is `V`. Single in-place pass; observably
different from `narrow_vars` followed by `apply_bindings`.

### 4.7a.0 Auxiliary: `representative θ y V` [N]

Before the main operation, we define the auxiliary `representative`
used at line 640 of the pseudocode below. Given a variable `y`, a
set `V` of retained variables, and bindings `θ`:

```
representative : Variable × Set<Variable> × Bindings → Option<Variable>

fn representative(y, V, θ):
    // Find y's equivalence-class anchor in θ.
    // In spec terms this is the canonical class id of y under the
    // union-find structure implied by θ's var-var equalities (§4.2.2).
    let c = class_of(θ, y)
    if c is None: return None            // y has no class in θ

    // Pick any class-member v ≠ y that is retained (v ∈ V).
    // If several exist, any is acceptable — see clause [N-ord] below.
    for v in members_of(θ, c):
        if v ≠ y AND v ∈ V:
            return Some(v)
    return None
```

**Normative clauses.**

- **[N]** The return type is `Option<Variable>`, never a general atom.
- **[N-ord]** When the equivalence class contains more than one
  retained member, the specific choice among them is NOT observable
  (see §19.2 on variable-ID non-observability). Any deterministic
  rule that selects a class member in `V` is conforming; implementations
  MAY memoize, parallelize, or re-order the iteration.
- **[N]** If `class_of(θ, y)` returns `None` (i.e., `y` has no class
  anchor in `θ`), the function MUST return `None`, and §4.7a then
  falls through to the substitute-resolved-value branch (line 644
  of the pseudocode).
- **[N]** If every class member of `y` is absent from `V`, the
  function MUST return `None`.

**Source reference [I].** HE's `rename_var` at
`hyperon-atom/src/matcher.rs:748-759` implements this by filtering
`self.binding_by_var` on matching binding-id and absence from
`to_remove`, yielding the first match. HashMap iteration order is
not observable.

### 4.7a.1 Operation

Operationally (HE reference: `hyperon-atom/src/matcher.rs:693-745`):

```
fn apply_bindings_to_atom_and_retain(
        θ: Bindings,
        a: Atom,
        V: Set<Variable>
) -> (Atom, Bindings):
    let dropped  = ∅            // variables about to leave scope
    let promoted = ∅            // renames introduced to preserve references
    for each (x ↦ v) in θ where x ∉ V:
        // x is leaving scope; substitute its resolved value into a
        let v_res = apply(θ, v)
        a = replace_var_occurrences(a, x, v_res)
        dropped = dropped ∪ { x }
    for each free variable y in a where y ∉ V:
        // y is orphaned by the drop; try to preserve via rename to a
        // live representative of its equivalence class, else substitute
        // its bound value in place
        match representative(y, V, θ):
            Some(z) where z ∈ V:
                a = replace_var_occurrences(a, y, z)
                promoted = promoted ∪ { (y, z) }
            None if resolve(θ, y) = Some(v_res):
                a = replace_var_occurrences(a, y, v_res)
                dropped = dropped ∪ { y }
            None:
                // y is unbound and has no representative in V;
                // leave in a (implementation-defined fate after exit)
    θ' = θ after removing every entry whose variable is in dropped
    return (a, θ')
```

**Observable effects [N].** Relative to `θ` and the input atom `a`,
this operation:

1. **Substitutes** the resolved values of variables leaving scope
   directly into `a`. Thus a variable that would otherwise be
   orphaned by the drop is replaced by its bound value in the
   propagated atom.
2. **Renames** free variables of `a` whose binding class has a live
   representative in `V` to that representative. The propagated atom
   therefore does not contain references to dropped variables that
   had equivalence-class ties to live ones.
3. **Drops** bindings whose variable is not in `V` from `θ`,
   producing `θ'`. The returned `θ'` is the bindings that propagate
   upward.

**Properties [N].**

- **Resolution preservation for in-scope variables.** For every
  `x ∈ V` ∩ dom(θ): `resolve(θ', x) = resolve(θ, x)` up to the
  renames recorded in `promoted`.
- **No dangling references.** If every free variable of the input
  `a` is in `V` or in `dom(θ)`, then every free variable of the
  output `a'` is in `V`.
- **Idempotence.** `apply_bindings_to_atom_and_retain(apply_bindings_
  to_atom_and_retain(θ, a, V), V)` equals the first call up to α.

**Distinction from `narrow_vars` + `apply_bindings`.** The
composition
`narrow_vars(θ, V)` then `apply_bindings(narrow_vars(θ, V), a)` does
NOT in general produce the same `(a', θ')`, because `narrow_vars`
preserves references to variables inside the retained-value
positions even when the referencing variable itself is dropped.
`apply_bindings_to_atom_and_retain` resolves or renames those
references inline. Implementations MUST use (or observably match)
this combined operation at frame exit.

**Source reference [I].** HE's
`Bindings::apply_and_retain` in `hyperon-atom/src/matcher.rs`
lines 693–745.

## 4.8 α-equivalence and capture avoidance [N]

### 4.8.1 Capture-avoidance at rename time [N]

The kernel interpreter calls `make_unique()` on a variable atom at well-
defined points (stack-frame entry for `chain`, `function`, and during
`eval`-query against the space; §06.3.1). This replaces the variable's ID
with a fresh unique ID, guaranteeing that variables in distinct scopes
never collide structurally.

This mechanism obviates the need for explicit α-conversion in `chain`,
`unify`, and `match`; those operations perform only structural
matching on the freshened variables.

### 4.8.2 α-equivalence of atoms [N]

Two atoms `a, b` are **α-equivalent**, written `a ≡α b`, iff there is
a bijection `ρ` on their free variables (as (name, ID) pairs) such that
the atom `a` with every free variable `x` replaced by `ρ(x)` is
structurally equal (§03.8) to `b`.

α-equivalence is used in:

- Observational equivalence (§19): internal variable IDs are not
  observable, so results are compared modulo `≡α`.
- The `=alpha` stdlib operation (§15.4).
- Conformance-test expected-output comparison.

### 4.8.3 α-equivalence of Bindings [N]

Two Bindings `θ₁, θ₂` are α-equivalent iff there is a bijection `ρ` on
`dom(θ₁) ∪ dom(θ₂)` such that:

- `ρ` maps equivalence classes of `θ₁` bijectively to equivalence
  classes of `θ₂`.
- For each class `C` in `θ₁` with value `v₁`, the corresponding class
  `ρ(C)` in `θ₂` has value `v₂` with `v₁ ≡α v₂` under `ρ`.
- For each class `C` in `θ₁` with no value, `ρ(C)` in `θ₂` also has no
  value.

## 4.9 Algorithmic form [N]

The inference rules of §4.3 correspond directly to a recursive
algorithm. The algorithm below is **normative** as an alternative
specification: any implementation whose matcher returns bindings-sets
equivalent to those produced by this algorithm is conforming, regardless
of internal strategy.

```
fn match_atoms(a: Atom, b: Atom) -> BindingsSet:
    case (kind(a), kind(b)):
        (Symbol s₁, Symbol s₂)     =>
            if s₁ == s₂ then { empty } else { }
        (Variable x, Variable y)   =>
            if x == y then { empty } else { { x ∼ y } }
        (Variable x, _)            =>
            { { x ↦ b } }
        (_, Variable y)            =>
            { { y ↦ a } }
        (Expression e₁, Expression e₂) =>
            if |e₁| != |e₂| then { } else:
                fold_left(zip(e₁.children, e₂.children),
                          init = { empty },
                          step = λ (acc, (c₁, c₂)).
                              flat_map (λ θ_acc.
                                flat_map (λ θ_sub.
                                  θ_acc ⊕ θ_sub)
                                (match_atoms(c₁, c₂)))
                                acc)
        (Grounded g₁, _)           when g₁ has custom matcher =>
            custom_match(g₁, b)
        (_, Grounded g₂)           when g₂ has custom matcher =>
            custom_match(g₂, a)
        (Grounded g₁, Grounded g₂) =>
            if eq_gnd(g₁, g₂) then { empty } else { }
        _                          =>
            { }
    then filter out θ with has_loops(θ)
```

## 4.10 Non-unification properties [N]

### 4.10.1 Asymmetry under custom matching

As noted in M-GND-CUSTOM-LEFT / M-GND-CUSTOM-RIGHT, the left-side
custom matcher is tried first. If the left side has a custom matcher,
the right-side custom matcher is never consulted for this match. This is
an **observable asymmetry** of the kernel matcher. Tests that depend on
it are valid; tests that assume full commutativity are not.

Custom matcher authors MAY implement symmetric behaviour by calling the
other direction as needed inside their matcher.

### 4.10.2 No occurs-check at binding time

Binding `x ↦ f(x)` is **permitted** at the moment of binding; the
resulting Bindings value is flagged as looped and is filtered out by
§4.4.4. This is a post-hoc occurs-check, not a pre-bind occurs-check.

Consequence: intermediate BindingsSet values may contain looped bindings
that are later discarded. Implementations MAY eliminate looped bindings
eagerly as an optimisation provided the observable result (the final
filtered BindingsSet) is the same.

### 4.10.3 Matching is not term unification in the Robinson sense

MeTTa's matching is asymmetric-with-split: it computes a BindingsSet,
not a single most-general unifier. This arises from (a) custom grounded
matchers producing splits, and (b) variable equalities being maintained
as union-find rather than substituted eagerly. Both choices are
preserved for bisimilarity.

## 4.11 Edge cases [N]

### 4.11.1 Same variable on both sides

```
Variable(x) ≈ Variable(x)  ⊣  empty
```

Same variable, no new binding introduced. (Rule M-VAR-VAR-SAME.)

### 4.11.2 Variable matches itself inside an expression

```
Variable(x) ≈ Expression([Variable(x), Variable(x)])
⊣  { x ↦ Expression([Variable(x), Variable(x)]) }
```

This bindings is looped (`x` resolves to an atom containing `x`) and is
filtered; the overall match fails.

### 4.11.3 Empty expressions

```
Expression([]) ≈ Expression([])  ⊣  empty
```

Two unit atoms match.

```
Expression([]) ≈ Expression([a])  — no match (lengths differ)
```

### 4.11.4 Grounded match against symbol

```
Grounded(g) ≈ Symbol(s)  — depends on g's custom matcher:
  if g has custom matcher, the custom matcher is called with Symbol(s)
  otherwise, no rule applies: no match
```

### 4.11.5 Variable on left, Grounded on right

Rule M-VAR-ATOM applies:

```
Variable(x) ≈ Grounded(g)  ⊣  { x ↦ Grounded(g) }
```

### 4.11.6 Two variables with same name but different IDs

```
Variable(v, 0) ≈ Variable(v, 1)  ⊣  { Variable(v,0) ∼ Variable(v,1) }
```

The two are distinct variables (different IDs); they are equated.

## 4.12 Normative pseudocode: `merge_bindings` [N]

```
fn merge(θ₁: Bindings, θ₂: Bindings) -> BindingsSet:
    let mut result = { θ₁ }
    for entry in θ₂.entries:
        result = flat_map (λ θ. apply(θ, entry)) result
    return filter (λ θ. !has_loops(θ)) result

where apply(θ, entry):
    case entry:
        (x ↦ v)  =>  add_var_binding(θ, x, v)
        (x ∼ y)  =>  add_var_equality(θ, x, y)
```

## 4.15 Fresh variables in error atoms [N, spec-3.0]

Error atoms (§C.1) MAY contain variable atoms — for example, when
`type_cast` (§7.4) emits `(Error $x (BadType T %Undefined%))` after
encountering an un-typed variable `$x`. The variable's ID at the point
of error emission depends on the implementation's freshening discipline
(§3.3.2): under MT-Shared, the ID is a function of the (non-observable)
allocation order across threads.

### 4.15.1 α-normalization at the observation boundary [N]

Conformance tests (§20) and bisimilarity proofs (§19) comparing error
atoms MUST normalize variable IDs by α-equivalence (§4.8.2). The
normalization replaces each free variable in the error atom with the
canonical name `$_n` where `n` is the variable's positional index in a
left-to-right traversal of the atom's free-variable set.

For example, the two error atoms

```
(Error $x#42 (BadType T %Undefined%))
(Error $y#7  (BadType T %Undefined%))
```

are α-equivalent (both have free variables `{$x#42}` and `{$y#7}`
respectively, both of cardinality 1) and normalize to the same
canonical form

```
(Error $_0 (BadType T %Undefined%))
```

### 4.15.2 Spec-cross-reference [N]

This requirement is consistent with §19.3 (α-equivalence for
observations) and §19.2 item 1 (variable IDs are not observable).
§4.15 is a clarification specifically targeting error atoms, whose ID
exposure was previously implicit in §19.3's general α rule.

### 4.15.3 Implementation guidance [I]

The conformance harness (§20) implements α-normalization via a
canonical-renaming pass applied before per-atom comparison; see
`verification/conformance_harness/alpha.py` for the reference
implementation.

## 4.16 Custom matcher purity [N, spec-3.0]

A custom-grounded matcher (§4.1.1) is a function

```
custom_match : GroundedAtom × Atom → BindingsSet
```

invoked synchronously by the kernel during matching (§04.3). Spec-3.0
specifies the **purity contract** for custom matchers; this is a
normative tightening of spec-2.x's silence on side effects.

### 4.16.1 Purity requirements [N, spec-3.0]

A conforming custom matcher MUST be a **pure function** of its inputs.
Specifically, the matcher MUST NOT:

1. **Mutate spaces.** Calls to `add-atom`, `remove-atom`, `replace`, or
   `change-state!` from within a matcher invocation are non-conforming.
2. **Perform I/O.** File reads/writes, network sends/receives,
   stdout/stderr writes (`println!`, `trace!`), and any other observable
   side effects are non-conforming.
3. **Access external state.** Reading the system clock, PID, environment
   variables, or any other source of time-varying or
   environment-dependent data is non-conforming.
4. **Allocate atoms with fresh variables.** The matcher's output is a
   BindingsSet over variables already present in its inputs. Introducing
   fresh variables (§3.3.2 freshening) at match time is non-conforming
   because (i) the variables would be invisible to the bindings
   propagation rules (§4.4) and (ii) two parallel matcher invocations
   could observably differ in their fresh ID allocations.
5. **Consult mutable global state in the host language.** Reading a
   global variable that may have been mutated by a prior `execute` call
   is non-conforming.

### 4.16.2 What IS allowed [N]

A conforming custom matcher MAY:

- Read its input atoms (the receiver and the partner) and inspect their
  structure recursively.
- Allocate purely-host-side data structures (Vec, HashMap, etc.) for
  internal computation, provided they are dropped before the matcher
  returns and have no external visibility.
- Recursively call other pure matchers or other pure structural-match
  helpers.
- Return a BindingsSet of any cardinality, including the empty set.

### 4.16.3 Stateful matching: use grounded operations instead [N]

Implementations needing stateful or side-effectful matching MUST
implement that behaviour via grounded **operations** (called from
`eval`, §06.4) rather than via the matcher protocol. The pattern:

```
;; Non-conforming: stateful matcher built into the grounded atom
(custom_match (StatefulMatcher state) pattern)
  => mutate state; return BindingsSet

;; Conforming: explicit grounded op called from eval
(eval (stateful-match (StatefulMatcher state) pattern))
  => grounded op executes, may mutate state, returns BindingsSet
     equivalent to a pure matcher's output
```

The eval-based form makes the side effects observable through the §06
side-effect stream, preserving bisimilarity (§19.1.3).

### 4.16.4 Bisimilarity implication [N, spec-3.0]

Spec-2.x was silent on matcher purity. Implementations whose matchers
performed side effects (e.g., logging match attempts) were arguably
conformant under the silence. Spec-3.0 closes this gap: matcher-side
side effects are now non-conformant. HE's `CustomMatch`
implementations (`hyperon-atom/src/lib.rs`) are pure functions; HE
0.2.10 conforms.

### 4.16.5 Rocq mechanization [N]

The mechanization (Workstream B) declares this requirement as the
axiom `gnd_match_pure` in `mechanization/Atoms.v`, with citation to
§4.16.1. The axiom states:

```coq
Axiom gnd_match_pure :
  forall (g : GroundedAtom) (p : atom) (st1 st2 : world_state),
    st1 = st2 ->
    custom_match g p st1 = custom_match g p st2.
```

This axiom is permitted under the spec-3.0 user constraint as a
citably-justified FFI-contract axiom (cite §4.16); it is not a
mechanization shortcut.

## 4.13 Source reference [I]

- HE matcher: `hyperon-atom/src/matcher.rs`.
- `Bindings` type lines 134–144.
- `match_atoms` top-level line 1074–1090.
- `Bindings::merge` lines 447–487.
- `Bindings::add_var_binding`, `::add_var_equality` lines 283–429.
- `Bindings::resolve` and cycle detection lines 241–279.
- `Bindings::narrow_vars` lines 518–551.

## 4.14 Conformance tests [N]

`conformance/T03-matching/` contains the normative test suite. Essential
test coverage includes:

- All 16 (MT(a), MT(b)) pairs enumerated in §4.3.2.
- Binding loops (must be filtered).
- Variable-equality across deep expressions.
- Custom grounded matcher asymmetry.
- Empty-expression matching (unit matches unit; not matching a non-empty
  expression).
- Match results are order-insensitive as multisets, but multiplicity is
  observable.
- `narrow_vars` preserves semantically-relevant bindings.
- α-equivalence of bindings under renaming.
