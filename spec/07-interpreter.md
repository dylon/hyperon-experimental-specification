# §07 — Top-Level Interpreter (`metta`)

★ The kernel (§06) provides the 13 minimal instructions that carry out
actual reduction. The **top-level interpreter** `metta()` is the
function users invoke to evaluate a MeTTa expression; it performs
type-driven dispatch, coordinates argument evaluation order, and filters
errors. The top-level interpreter is expressed in terms of the kernel
via a call to the native function `metta_impl` (through the
`(call-native …)` kernel instruction, §06.14).

## 7.1 Signature [N]

```
metta : Atom × Type × DynSpace × Bindings → ⟦(Atom, Bindings)⟧
```

Inputs:

- `a` — atom to evaluate.
- `T` — expected return type (`%Undefined%` by default, i.e. no
  constraint).
- `S` — context atomspace.
- `θ` — initial variable bindings (empty on top-level user calls).

Output: a multiset (BindingsSet-like) of `(result_atom, bindings)` pairs
representing all observational alternatives. Multiplicity is observable
through `collapse-bind` (§04.5.3).

## 7.2 Top-level configurations [N]

The top-level interpreter has its own SOS layer above the §06 kernel.
A **top-level configuration** is a quintuple

```
C^top ::= ⟨ a, T, Σ, μ, R ⟩
```

where:

- `a` — current atom under top-level interpretation.
- `T` — expected return type (atom-of-type Type).
- `Σ` — current space.
- `μ` — module context (§6.1.3).
- `R` — accumulated result multiset, of type `⟦(Atom, Bindings)⟧`.

The **initial top-level configuration** for evaluating atom `a₀` against
expected type `T₀` in space `Σ₀` and module `μ₀` is

```
C^top_init(a₀, T₀, Σ₀, μ₀)  =  ⟨ a₀, T₀, Σ₀, μ₀, ∅ ⟩
```

A **final top-level configuration** is a configuration whose first
component is the symbol `done`:

```
C^top_final  =  ⟨ done, T, Σ, μ, R ⟩
```

The result of evaluation is then `R`.

### 7.2.1 Top-level step relation [N]

The top-level step relation is

```
C^top  →ᵗ  C^top′
```

with reflexive-transitive closure `→ᵗ*`. The §07 SOS rules in
§7.3–§7.11 define this relation case-analytically on `a` and its
meta-type `m = MT(a)`. Multistep evaluation `C^top_init(a, T, Σ, μ)
→ᵗ* C^top_final` collects results into `R`; bisimilarity (§19) compares
the final `R` modulo α and modulo multiset order.

The relation is structured as a tree of mutually-recursive rule sets:

```
metta                  (§7.3)
  ├── type_cast        (§7.4)
  └── interpret_expr   (§7.5)
        ├── interpret_function   (§7.6)
        │     └── interpret_args (§7.7)
        ├── interpret_tuple      (§7.8)
        └── metta_call           (§7.9)
              └── kernel bridge  (§7.12)
```

Each non-leaf rule produces a finite multiset of sub-configurations
whose evaluations are independently scheduled (cf. §06's plan
discipline). The composite relation is non-deterministic but its
multiset of final results is determinate modulo the §19 quotients
(determinism modulo permutation, §D.1).

### 7.2.2 Notation conventions for §07 SOS [N]

- Lowercase `a, b, c` range over atoms, `s` over symbols, `x, y` over
  variables, `T, U` over types, `θ, θ′, θ″` over Bindings.
- `m = MT(a)` denotes the meta-type of `a` (§3.7).
- `head(a)`, `tail(a)`, `children(a)`, `arity(a)` are the standard
  expression accessors (§3.5).
- `is_func(T)` denotes the predicate that `T` has the shape
  `(-> A₁ … Aₙ R)` with `n ≥ 1` (§8.3.1).
- `arg_types(f)` and `ret_type(f)` decompose a function type
  `f = (-> A₁ … Aₙ R)` into its argument types and return type.
- `get_atom_types(Σ, a)` — §8.7. Always non-empty (§8.7.1); returns
  `[%Undefined%]` for atoms with no synthesized type declarations.
- `match_types(T₁, T₂, θ)` — §8.5.0b interpreter-level type-matching.
  Returns a BindingsSet (multiset of Bindings).
- `θ′ ∈ θ.merge(θ″)` — §4.4.3 left-associative merge, producing zero
  or more merged bindings.
- `R ⊎ R′` — multiset union.
- `mark(r, eval)` — apply the §3.4 evaluation marker to expression `r`.
- `Error_expr(a)` is the predicate "atom `a` matches the pattern
  `(Error _ _)` or `(Error _ _ _)` per §C.1.1".

## 7.3 `metta` SOS rules [N]

### 7.3.1 M-METTA-ERROR — short-circuit on Error inputs

```
       Error_expr(a)
      ───────────────────────────────────────────────── (M-METTA-ERROR)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ  ⟨ done, T, Σ, μ, R ⊎ ⟦(a, θ)⟧ ⟩
```

[where `θ` is the in-effect bindings carried alongside `a`; see §7.2.3]

### 7.3.2 M-METTA-EMPTY — short-circuit on Empty input

```
       a = Empty
      ───────────────────────────────────────────────── (M-METTA-EMPTY)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ  ⟨ done, T, Σ, μ, R ⊎ ⟦(Empty, θ)⟧ ⟩
```

### 7.3.3 M-METTA-FAST-TYPE — meta-type or wildcard type match

```
       m = MT(a)         T = Atom  ∨  T = m  ∨  m = Variable
      ────────────────────────────────────────────────────── (M-METTA-FAST-TYPE)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ  ⟨ done, T, Σ, μ, R ⊎ ⟦(a, θ)⟧ ⟩
```

This rule implements the §7.4-original P2 clause: when the expected
type is the wildcard `Atom`, or matches the input's meta-type, or the
input is itself a Variable, the atom is returned unchanged.

### 7.3.4 M-METTA-MARKED-EVAL — already-evaluated expression

```
       MT(a) = Expression       a is marked evaluated (§3.4)
      ───────────────────────────────────────────────── (M-METTA-MARKED-EVAL)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ  ⟨ done, T, Σ, μ, R ⊎ ⟦(a, θ)⟧ ⟩
```

The §3.4 marker is an optimization that prevents infinite re-evaluation
of self-evaluating expressions; see §7.3.7 for the marker's
introduction rule.

### 7.3.5 M-METTA-CAST — cast Symbol / Grounded / unit through type_cast

```
       MT(a) ∈ {Symbol, Grounded}  ∨  a = ()
       ⟨ a, T, Σ, μ, ∅ ⟩  →ᵗ_cast*  ⟨ done, T, Σ, μ, R′ ⟩
      ──────────────────────────────────────────────────────────── (M-METTA-CAST)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ  ⟨ done, T, Σ, μ, R ⊎ R′ ⟩
```

where `→ᵗ_cast*` denotes the multistep relation defined by the
type_cast rules of §7.4.

### 7.3.6 M-METTA-DISPATCH-EXPR — dispatch unmarked expression

```
       MT(a) = Expression      a is NOT marked evaluated
       ⟨ a, T, Σ, μ, ∅ ⟩  →ᵗ_expr*  ⟨ done, T, Σ, μ, R_succ ⊎ R_err ⟩
       partition_results(R_succ, R_err)
      ─────────────────────────────────────────────────────────────── (M-METTA-DISPATCH-EXPR)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ  ⟨ done, T, Σ, μ, R ⊎ project(R_succ, R_err) ⟩
```

where `→ᵗ_expr*` is the multistep relation defined by the
interpret_expression rules of §7.5, `partition_results` separates
result pairs `(r, θ)` into `R_succ = ⟦(r, θ) | ¬Error_expr(r)⟧` and
`R_err = ⟦(r, θ) | Error_expr(r)⟧`, and

```
project(R_succ, R_err) =
  if R_succ ≠ ∅ then mark_self_evals(R_succ)
                else R_err
```

`mark_self_evals` applies the §7.3.7 self-evaluation marker.

### 7.3.7 M-EXPR-SELF-EVAL — self-evaluation marker introduction [N]

```
       (r, θ) ∈ R_succ      MT(r) = Expression       r ≡α a
      ───────────────────────────────────────────────── (M-EXPR-SELF-EVAL)
       mark_self_evals(R_succ ⊎ ⟦(r, θ)⟧) =
         mark_self_evals(R_succ) ⊎ ⟦(mark(r, eval), θ)⟧
```

The marker is introduced **iff** the result is α-equivalent to the
original input — i.e., the expression evaluated to itself (is
self-evaluating / irreducible at this step). HE's `check_alternatives`
(`lib/src/metta/interpreter.rs` around line 1092) implements this
discipline. Implementations that mark a strict subset are conforming;
implementations that mark a superset (every expression success) are
NOT conforming, because they would short-circuit future `metta` calls
that need to re-check expected-type dispatch.

The α-equivalence premise (`r ≡α a`) is normative for spec-3.0 and
strictly tighter than the spec-2.x prose form ("`r == a`") — variable
ID differences in fresh-renamed expressions MUST NOT block the
optimization.

## 7.4 `type_cast` SOS rules [N]

`type_cast` is a sub-relation `→ᵗ_cast` over top-level configurations
whose input atom satisfies `MT(a) ∈ {Symbol, Grounded}` or `a = ()`.

### 7.4.1 M-CAST-DRAW — draw a candidate type

```
       types = get_atom_types(Σ, a)
       Choose t ∈ types non-deterministically
       match_types(t, T, θ)  =  Θ_match
       Θ_match ≠ ∅
      ────────────────────────────────────────────────────────────── (M-CAST-MATCH)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ_cast
         ⟨ done, T, Σ, μ, R ⊎ ⟦(a, θ′) | θ′ ∈ Θ_match⟧ ⟩
```

[Note: implementations MUST NOT collapse the BindingsSet `Θ_match`
to a single representative; multiplicity is observable per §4.5.3.]

### 7.4.2 M-CAST-NO-MATCH-ALL — every candidate type fails

```
       types = get_atom_types(Σ, a)
       ∀ t ∈ types.  match_types(t, T, θ) = ∅
      ────────────────────────────────────────────────────────────── (M-CAST-NO-MATCH-ALL)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ_cast
         ⟨ done, T, Σ, μ, R ⊎ ⟦((Error a (BadType T t)), θ) | t ∈ types⟧ ⟩
```

### 7.4.3 M-CAST-UNDEFINED — singleton %Undefined% candidate

```
       get_atom_types(Σ, a) = [%Undefined%]
       match_types(%Undefined%, T, θ) = {θ}        [TMATCH-UNDEF-LEFT, §8.5.1]
      ────────────────────────────────────────────────────────────── (M-CAST-UNDEFINED)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ_cast  ⟨ done, T, Σ, μ, R ⊎ ⟦(a, θ)⟧ ⟩
```

This rule is a derived special case of M-CAST-MATCH, separated for
clarity: when no type declarations exist for `a`, the liberal default
returns `(a, θ)` without type-error generation.

### 7.4.4 Implementation guidance [I]

The pseudocode-form below is informative; it is the algorithmic gloss
of M-CAST-MATCH / M-CAST-NO-MATCH-ALL / M-CAST-UNDEFINED, equivalent to
the SOS rules under the §19 observability quotients:

```
fn type_cast(a, θ, T, Σ) -> ⟦(Atom, Bindings)⟧:
    types = get_atom_types(Σ, a)       # NEVER empty per §8.7.1
    no_match = ⟦⟧
    matched = ⟦⟧
    for t in types:
        match_set = match_types(t, T, θ)   # BindingsSet
        if match_set ≠ ∅:
            for θ′ in match_set:
                matched ⊎= ⟦(a, θ′)⟧
        else:
            no_match ⊎= ⟦t⟧
    if matched ≠ ∅:
        return matched
    else:
        return ⟦((Error a (BadType T t)), θ) for t in no_match⟧
```

**Typing of pseudocode variables.** `match_types` returns a
`BindingsSet` (a multiset of Bindings; §4.1). Each element `θ′` of
`match_set` is a single `Bindings`. The comprehension yields one
`(Atom, Bindings)` pair per alternative in the multiset.
Implementations MUST NOT collapse the multiset to a single
representative — non-determinism branching in §7.5 and §06 depends on
preserving every alternative.

The "interpreter-level" `match_types` of §8.5.0b governs the match
calls here; the `Atom`-wildcard rule therefore also applies, so an
expected type `T = Atom` always succeeds regardless of the
synthesized type. This is consistent with M-METTA-FAST-TYPE which
short-circuits before reaching `type_cast`.

## 7.5 `interpret_expression` SOS rules [N]

`interpret_expression` is the sub-relation `→ᵗ_expr` over top-level
configurations whose input atom satisfies `MT(a) = Expression` and
`a` is not marked evaluated.

### 7.5.1 M-EXPR-HEAD-BAD-TYPE — head has a type error

```
       a = (op . args)
       head_has_bad_type(op, Σ, μ)        [helper, §7.5.4]
       errs = ⟦(Error op (BadArgType …)) for each bad type detected⟧
      ────────────────────────────────────────────────────────────── (M-EXPR-HEAD-BAD-TYPE)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ_expr  ⟨ done, T, Σ, μ, R ⊎ ⟦(e, θ) | e ∈ errs⟧ ⟩
```

### 7.5.2 M-EXPR-FUNC-PATH — try function-typed interpretations

```
       a = (op . args)
       op_types = get_atom_types(Σ, op)
       func_types = ⟦f ∈ op_types | is_func(f)⟧
       func_types ≠ ∅
       For each f ∈ func_types:
         check_if_function_type_is_applicable(a, f, T, Σ, μ, θ)
            ↦ Ok(Θ_check)  ⟶  ∀ θ′ ∈ Θ_check.
                                interpret_function(a, f, T, Σ, μ, θ′)
                                                  ↦ R_func(f, θ′)
            ↦ Err(es)      ⟶  R_err(f) := ⟦(e, θ) | e ∈ es⟧
       R_func_total = ⊎_{f, θ′} R_func(f, θ′)
      ────────────────────────────────────────────────────────────── (M-EXPR-FUNC-PATH)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ_expr
         ⟨ done, T, Σ, μ, R ⊎ resolve(R_func_total, ⊎_f R_err(f), op_types) ⟩
```

The `resolve` helper (§7.5.3) implements the **error-preferring
resolution** rule.

### 7.5.3 M-EXPR-RESOLVE — tuple-first resolution

```
       resolve(R_func_total, R_func_errs, op_types) =
         R_tuple ⊎ R_func_total ⊎ R_func_errs  (tuple alternatives first, then function alternatives)
       where R_tuple = interpret_tuple(a, Σ, μ, θ)  if (∃ t ∈ op_types. ¬is_func(t) ∨ t = %Undefined%) ∨ op_types = ∅
                       ∅                              otherwise
```

(spec-3.0.4 revision.) Tuple alternatives are emitted **before**
function-application alternatives in the result stream. This aligns
with HE's `interpret_expression` implementation
(`lib/src/metta/interpreter.rs:1185`: `Box::new(tuple.chain(func))`).
Earlier spec drafts described an "error-preferring" policy where
function alternatives suppressed tuple errors when successful; in
practice HE chains both result streams unconditionally and lets
downstream filtering handle errors.

The full result stream is the multiset union of:
1. tuple alternatives (when `R_tuple` applies),
2. successful function alternatives,
3. function-side errors.

Per §19.9.2 (spec-3.0.4), result-stream order is observable up to
multiset equality only — programs that need a specific alternative
must filter explicitly.

### 7.5.4 Helper: `head_has_bad_type` [N]

```
head_has_bad_type(op, Σ, μ) ⟺ MT(op) = Expression ∧
  ∃ s ∈ get_atom_types(Σ, op).  s = (Error _ (BadArgType _ _ _))
```

The helper detects nested-call type errors that propagate from
sub-expression heads.

### 7.5.5 Implementation guidance [I]

The informative pseudocode form (equivalent under §19 to the SOS
rules above):

```
fn interpret_expression(a, T, Σ, μ, θ) -> ⟦(Atom, Bindings)⟧:
    op = head(a); args = tail(a)

    if head_has_bad_type(op, Σ, μ):
        return ⟦((Error op (BadArgType …)), θ) for each bad type⟧

    op_types = get_atom_types(Σ, op)

    func_errors = ⟦⟧
    func_results = ⟦⟧
    for f in op_types filtered for is_func(f):
        check = check_if_function_type_is_applicable(a, f, T, Σ, μ, θ)
        if check is Err(errors):
            func_errors ⊎= ⟦(e, θ) for e in errors⟧
        else:
            ret = ret_type(f)
            if ret == Expression:    # avoid Expression acting as Atom-top
                ret = %Undefined%
            for θ′ in check.successes:
                for (r, θ″) in interpret_function(a, f, T, Σ, μ, θ′):
                    func_results ⊎= metta(r, ret, Σ, μ, θ″)

    if func_results ≠ ∅:
        return func_results

    # tuple fall-through
    tuple_results = ⟦⟧
    if (∃ t ∈ op_types. ¬is_func(t) ∨ t == %Undefined%) ∨ op_types == ⟦⟧:
        for (r, θ′) in interpret_tuple(a, Σ, μ, θ):
            tuple_results ⊎= metta(r, T, Σ, μ, θ′)

    return tuple_results ⊎ func_errors
```

## 7.6 `interpret_function` SOS rules [N]

For an expression whose head has a function type. Sub-relation
`→ᵗ_func` over `(a, op_type, ret_type, Σ, μ, θ, R)`.

### 7.6.1 M-FUNC-OP-EVAL — evaluate the head

```
       a = (op . args)
       metta(op, op_type, Σ, μ, θ)  ↦  Θ_op   (multiset of (h, θ′))
      ────────────────────────────────────────────────────────────── (M-FUNC-OP-EVAL)
       ⟨ interpret_function(a, op_type, T, Σ, μ, θ), R ⟩  →ᵗ_func
         ⟨ done, R ⊎ ⊎_{(h, θ′) ∈ Θ_op} dispatch_func(h, args, op_type, T, Σ, μ, θ′) ⟩

       dispatch_func(h, args, op_type, T, Σ, μ, θ′) =
         if Error_expr(h) ∨ h = Empty:
           ⟦(h, θ′)⟧                                     (M-FUNC-OP-ERROR)
         else:
           ⊎_{(t, θ″) ∈ interpret_args(args, arg_types(op_type), Σ, μ, θ′)}
             reconstruct_or_propagate(h, t, θ″)         (M-FUNC-RECONSTRUCT)
```

### 7.6.2 M-FUNC-RECONSTRUCT — reconstruct evaluated expression

```
       reconstruct_or_propagate(h, t, θ″) =
         if Error_expr(t) ∨ t = Empty:
           ⟦(t, θ″)⟧
         else:
           ⟦((h ++ t.children), θ″)⟧
```

where `(h ++ t.children)` denotes prepending `h` to the children of
the evaluated tail expression `t` (which by construction is an
expression by §7.7).

### 7.6.3 Implementation guidance [I]

```
fn interpret_function(a, op_type, T, Σ, μ, θ) -> ⟦(Atom, Bindings)⟧:
    op = head(a); args = tail(a)
    arg_types = arg_types(op_type)
    results = ⟦⟧
    for (h, θ′) in metta(op, op_type, Σ, μ, θ):
        if Error_expr(h) ∨ h = Empty:
            results ⊎= ⟦(h, θ′)⟧
        else:
            for (t, θ″) in interpret_args(args, arg_types, Σ, μ, θ′):
                if Error_expr(t) ∨ t = Empty:
                    results ⊎= ⟦(t, θ″)⟧
                else:
                    results ⊎= ⟦(reconstruct(h, t), θ″)⟧
    return results
```

`reconstruct(h, t)` re-wraps the evaluated head and evaluated tail into
an expression.

## 7.7 `interpret_args` SOS rules [N]

Sub-relation `→ᵗ_args` over `(args, arg_types, Σ, μ, θ, R)`.

### 7.7.1 M-ARGS-EMPTY — base case

```
       args = ⟨⟩       arg_types = ⟨⟩
      ────────────────────────────────────────────────────────────── (M-ARGS-EMPTY)
       ⟨ args, arg_types, Σ, μ, θ, R ⟩  →ᵗ_args
         ⟨ done, R ⊎ ⟦((), θ)⟧ ⟩
```

### 7.7.2 M-ARGS-EVAL-HEAD — evaluate first argument

```
       args = ⟨head_arg ; tail_args⟩
       arg_types = ⟨head_type ; tail_types⟩
       metta(head_arg, head_type, Σ, μ, θ)  ↦  Θ_h
      ────────────────────────────────────────────────────────────── (M-ARGS-EVAL-HEAD)
       ⟨ args, arg_types, Σ, μ, θ, R ⟩  →ᵗ_args
         ⟨ done, R ⊎ ⊎_{(h, θ′) ∈ Θ_h} dispatch_args(h, head_arg, tail_args, tail_types, Σ, μ, θ′) ⟩

       dispatch_args(h, head_arg, tail_args, tail_types, Σ, μ, θ′) =
         if (Error_expr(h) ∨ h = Empty) ∧ h ≠ head_arg:
           ⟦(h, θ′)⟧                                     (real-change short-circuit)
         else:
           ⊎_{(t, θ″) ∈ interpret_args(tail_args, tail_types, Σ, μ, θ′)}
             cons_or_propagate(h, t, θ″)
```

The "real-change short-circuit" suppresses spurious Error/Empty
propagation when the argument's evaluation produced the same atom
(e.g., a Variable argument whose binding is already in `θ`).

### 7.7.3 M-ARGS-CONS — cons head onto evaluated tail

```
       cons_or_propagate(h, t, θ″) =
         if Error_expr(t) ∨ t = Empty:
           ⟦(t, θ″)⟧
         else:
           ⟦(cons(h, t), θ″)⟧
```

### 7.7.4 Argument evaluation order [N]

- Arguments are evaluated **left-to-right**, one at a time.
- The result of evaluating an argument establishes new bindings which
  are carried into the evaluation of the next argument (rule
  M-ARGS-EVAL-HEAD propagates `θ′` into the recursive sub-call).
- When an argument's expected type is a meta-type (e.g. `Atom`,
  `Expression`), the argument is passed through without further
  evaluation by virtue of M-METTA-FAST-TYPE (§7.3.3).

## 7.8 `interpret_tuple` SOS rules [N]

Sub-relation `→ᵗ_tuple` over `(a, Σ, μ, θ, R)`. Used as the fall-back
when no function-typed interpretation succeeds (§7.5.3).

### 7.8.1 M-TUPLE-EMPTY — empty children

```
       a = (); ∨; children(a) = ⟨⟩
      ────────────────────────────────────────────────────────────── (M-TUPLE-EMPTY)
       ⟨ a, Σ, μ, θ, R ⟩  →ᵗ_tuple  ⟨ done, R ⊎ ⟦(a, θ)⟧ ⟩
```

### 7.8.2 M-TUPLE-EVAL-HEAD — evaluate first child

```
       children(a) = ⟨head ; tail⟩      tail_as_expr = (tail)
       metta(head, %Undefined%, Σ, μ, θ)  ↦  Θ_h
      ────────────────────────────────────────────────────────────── (M-TUPLE-EVAL-HEAD)
       ⟨ a, Σ, μ, θ, R ⟩  →ᵗ_tuple
         ⟨ done, R ⊎ ⊎_{(h, θ′) ∈ Θ_h} dispatch_tuple(h, tail_as_expr, Σ, μ, θ′) ⟩

       dispatch_tuple(h, tail_as_expr, Σ, μ, θ′) =
         if Error_expr(h) ∨ h = Empty:
           ⟦(h, θ′)⟧
         else:
           ⊎_{(t, θ″) ∈ interpret_tuple(tail_as_expr, Σ, μ, θ′)}
             cons_or_propagate(h, t, θ″)
```

A tuple expression evaluates each child with expected type
`%Undefined%`. The output is a reconstructed expression whose children
are the evaluated children.

## 7.9 `metta_call` SOS rules [N]

`metta_call` is the low-level dispatch that actually invokes kernel
`eval`. It is the §07-layer counterpart of the kernel's `eval` step
(§06.4). The dispatch ultimately flows through a kernel `(eval …)`
instruction (§7.12 bridge), not a direct Rust-level call to `execute`.

### 7.9.1 M-CALL-ERROR — short-circuit on Error inputs

```
       Error_expr(a)
      ────────────────────────────────────────────────────────────── (M-CALL-ERROR)
       ⟨ metta_call(a, T, Σ, μ, θ), R ⟩  →ᵗ_call
         ⟨ done, R ⊎ ⟦(a, θ)⟧ ⟩
```

### 7.9.2 M-CALL-EXEC-OK — grounded op execute returns Ok

```
       a = (op . args)         op is executable grounded
       op.execute(args)  =  Ok(output_pairs)
       For each (r, θ_r) ∈ output_pairs:
         For each θ_merged ∈ θ_r.merge(θ):
           metta(r, T, Σ, μ, θ_merged)  ↦  Θ_r
       R_total = ⊎_{(r, θ_r), θ_merged} Θ_r
      ────────────────────────────────────────────────────────────── (M-CALL-EXEC-OK)
       ⟨ metta_call(a, T, Σ, μ, θ), R ⟩  →ᵗ_call  ⟨ done, R ⊎ R_total ⟩
```

### 7.9.3 M-CALL-EXEC-RUNTIME — grounded op execute returns Runtime error

```
       a = (op . args)         op is executable grounded
       op.execute(args)  =  Err(Runtime(msg))
      ────────────────────────────────────────────────────────────── (M-CALL-EXEC-RUNTIME)
       ⟨ metta_call(a, T, Σ, μ, θ), R ⟩  →ᵗ_call
         ⟨ done, R ⊎ ⟦((Error a sym(msg)), θ)⟧ ⟩
```

### 7.9.4 M-CALL-EXEC-NOREDUCE — grounded op cannot reduce

```
       a = (op . args)         op is executable grounded
       op.execute(args)  =  Err(NoReduce)
      ────────────────────────────────────────────────────────────── (M-CALL-EXEC-NOREDUCE)
       ⟨ metta_call(a, T, Σ, μ, θ), R ⟩  →ᵗ_call  ⟨ done, R ⊎ ⟦(a, θ)⟧ ⟩
```

### 7.9.5 M-CALL-EXEC-INCORRECT — grounded op argument-type mismatch

```
       a = (op . args)         op is executable grounded
       op.execute(args)  =  Err(IncorrectArgument)
      ────────────────────────────────────────────────────────────── (M-CALL-EXEC-INCORRECT)
       ⟨ metta_call(a, T, Σ, μ, θ), R ⟩  →ᵗ_call  ⟨ done, R ⊎ ⟦(a, θ)⟧ ⟩
```

### 7.9.6 M-CALL-QUERY-MATCH — non-grounded head; space query matches

```
       a is not a grounded-executable expression
       query(Σ, (= a $X))  =  Q ≠ ∅
       For each θ_q ∈ Q:
         For each θ_merged ∈ θ_q.merge(θ):
           ¬θ_merged.has_loops      θ_merged.has_value($X)
           x_val = θ_merged.resolve($X)
           metta(x_val, T, Σ, μ, θ_merged)  ↦  Θ_q
       R_total = ⊎_{θ_q, θ_merged} Θ_q
       R_total ≠ ∅
      ────────────────────────────────────────────────────────────── (M-CALL-QUERY-MATCH)
       ⟨ metta_call(a, T, Σ, μ, θ), R ⟩  →ᵗ_call  ⟨ done, R ⊎ R_total ⟩
```

### 7.9.7 M-CALL-QUERY-EMPTY — non-grounded head; no query match

```
       a is not a grounded-executable expression
       query(Σ, (= a $X))  =  ∅
      ────────────────────────────────────────────────────────────── (M-CALL-QUERY-EMPTY)
       ⟨ metta_call(a, T, Σ, μ, θ), R ⟩  →ᵗ_call  ⟨ done, R ⊎ ⟦(a, θ)⟧ ⟩
```

### 7.9.8 M-CALL-EMPTY-RESULT — overall empty-result fallthrough

```
       After all M-CALL-* rules above, accumulated R_total = ∅
      ────────────────────────────────────────────────────────────── (M-CALL-EMPTY-RESULT)
       ⟨ metta_call(a, T, Σ, μ, θ), R ⟩  →ᵗ_call  ⟨ done, R ⊎ ⟦(Empty, θ)⟧ ⟩
```

When no execute-result and no query-match fire, return the singleton
`(Empty, θ)` to mark "no result".

### 7.9.9 `metta_call` CPS split [N]

HE's `metta_call` is implemented as a CPS split (§6.13.1): a `chain`
frame schedules an inner `evalc` and a `call-native`-wrapped
continuation `metta_call_return` consumes the result. The
continuation has four observable branches on the inner result
(`lib/src/metta/interpreter.rs` `metta_call_return`, lines ~1440-1469):

| Inner `evalc` result   | `metta_call_return` behaviour                                                                                    |
|------------------------|------------------------------------------------------------------------------------------------------------------|
| `NotReducible`         | Returns the **original** call atom wrapped in `(return …)` — i.e., the expression evaluates to itself.           |
| `Empty`                | Propagates `Empty`; the branch is dropped at top level (§6.3.5).                                                 |
| `(Error …)` expression | Propagates the error atom unchanged wrapped in `(return …)`.                                                     |
| Any other atom `r`     | Recurses via `(metta r T S)` — i.e., the top-level interpreter is re-entered with the expected type `T` and `S`. |

The "return the original atom on `NotReducible`" case is critical:
it distinguishes irreducible expressions from failed evaluations.
The §7.9.4 rule M-CALL-EXEC-NOREDUCE captures exactly this distinction
at the SOS level (returns `(a, θ)`, not `Empty`).

Conforming implementations that do NOT use a CPS split MUST produce
the same observable dispatch: M-CALL-* rules above are normative; the
CPS implementation is one valid scheduling strategy.

### 7.9.10 Implementation guidance [I]

```
fn metta_call(a, T, Σ, μ, θ) -> ⟦(Atom, Bindings)⟧:
    if Error_expr(a):
        return ⟦(a, θ)⟧

    op = head(a); args = tail(a)
    results = ⟦⟧
    if op is executable grounded atom:
        match op.execute(args):
            Ok(output_pairs):
                for (r, θ_r) in output_pairs:
                    for θ_merged in θ_r.merge(θ):
                        results ⊎= metta(r, T, Σ, μ, θ_merged)
            Runtime(msg):
                return ⟦((Error a sym(msg)), θ)⟧
            NoReduce:
                return ⟦(a, θ)⟧
            IncorrectArgument:
                return ⟦(a, θ)⟧
    else:
        Q = query(Σ, (= a $X))
        if Q ≠ ∅:
            for θ_q in Q:
                for θ_merged in θ_q.merge(θ):
                    if ¬θ_merged.has_loops ∧ θ_merged.has_value($X):
                        x_val = θ_merged.resolve($X)
                        results ⊎= metta(x_val, T, Σ, μ, θ_merged)
        else:
            results ⊎= ⟦(a, θ)⟧

    if results == ⟦⟧:
        return ⟦(Empty, θ)⟧
    else:
        return results
```

## 7.10 `check_if_function_type_is_applicable` SOS rules [N]

Sub-relation `→ᵗ_check` returning either `Err(es)` (a sequence of error
atoms) or `Ok(Θ)` (a BindingsSet of successful argument-checks).

### 7.10.1 M-CHECK-ARITY-MISMATCH — arity does not match

```
       arity(f) ≠ arity(a) - 1
      ────────────────────────────────────────────────────────────── (M-CHECK-ARITY-MISMATCH)
       check_if_function_type_is_applicable(a, f, T, Σ, μ, θ)
         ↦  Err(⟦(Error a IncorrectNumberOfArguments)⟧)
```

### 7.10.2 M-CHECK-ARGS-LOOP — iterate per-argument check

```
       arity(f) = arity(a) - 1 = n
       results₀ = {θ}                     errors₀ = ⟦⟧
       For idx ∈ 1..n:
         For each r ∈ results_{idx-1}:
           check_argument_type(a.children[idx], f.arg_types[idx-1], Σ, μ, r) ↦ Cs
           For each c ∈ Cs:
             if c = Err(t):
               errors_idx ⊎= ⟦(Error a (BadArgType (idx-1) f.arg_types[idx-1] t))⟧
             if c = Ok(b):
               results_idx ∪= {b}
       results = results_n      errors = ⊎_{idx} errors_idx
       results_ret = ⋃_{r ∈ results} match_types(T, ret_type(f), r)
       errors_ret = ⟦(Error a (BadType T ret_type(f))) | r ∈ results, match_types(T, ret_type(f), r) = ∅⟧
       errors_total = errors ⊎ errors_ret
       results_ret ≠ ∅
      ────────────────────────────────────────────────────────────── (M-CHECK-ARGS-OK)
       check_if_function_type_is_applicable(a, f, T, Σ, μ, θ)
         ↦  Ok(results_ret)
```

### 7.10.3 M-CHECK-ARGS-FAIL — empty success result

```
       (premises of M-CHECK-ARGS-LOOP up to results_ret)
       results_ret = ∅
      ────────────────────────────────────────────────────────────── (M-CHECK-ARGS-FAIL)
       check_if_function_type_is_applicable(a, f, T, Σ, μ, θ)
         ↦  Err(errors_total)
```

### 7.10.4 Implementation guidance [I]

```
fn check_if_function_type_is_applicable(a, f, T, Σ, μ, θ)
  -> Err(⟦Atom⟧) | Ok(⟦Bindings⟧):

    if arity(f) ≠ arity(a) - 1:
        return Err(⟦(Error a IncorrectNumberOfArguments)⟧)

    errors = ⟦⟧
    results = {θ}
    for idx in 1..arity(a):
        arg = a.children[idx]
        next = ∅
        for r in results:
            check = check_argument_type(arg, f.arg_types[idx-1], Σ, μ, r)
            for c in check:
                if c is Err(t):
                    errors ⊎= ⟦(Error a (BadArgType (idx-1) f.arg_types[idx-1] t))⟧
                if c is Ok(b):
                    next ∪= {b}
        results = next

    # return-type check
    next = ∅
    for r in results:
        matched = match_types(T, ret_type(f), r)
        if matched = ∅:
            errors ⊎= ⟦(Error a (BadType T ret_type(f)))⟧
        else:
            next ∪= matched
    results = next

    if results = ∅:
        return Err(errors)
    else:
        return Ok(results)
```

## 7.11 `check_argument_type` SOS rules [N]

Sub-relation `→ᵗ_argtype` returning a sequence of `Err(t)` (failed
type) or `Ok(b)` (success bindings) values.

### 7.11.1 M-CHECK-ARGTYPE-DRAW — per-actual-type alternative

```
       actual_types = get_atom_types(Σ, arg)
      ────────────────────────────────────────────────────────────── (M-CHECK-ARGTYPE-DRAW)
       check_argument_type(arg, expected_type, Σ, μ, θ)
         ↦  ⟨ outcome(t) | t ∈ actual_types ⟩

       outcome(t) =
         match_types(expected_type, t, θ)  =  ∅       ⟹  Err(t)
         match_types(expected_type, t, θ)  =  Θ ≠ ∅   ⟹  Ok(b) for each b ∈ Θ
```

### 7.11.2 Implementation guidance [I]

```
fn check_argument_type(arg, expected_type, Σ, μ, θ) -> ⟦Err(Type) | Ok(Bindings)⟧:
    actual_types = get_atom_types(Σ, arg)
    result = ⟦⟧
    for t in actual_types:
        matched = match_types(expected_type, t, θ)
        if matched = ∅:
            result ⊎= ⟦Err(t)⟧
        else:
            result ⊎= ⟦Ok(m) | m ∈ matched⟧
    return result
```

## 7.12 Bridge to kernel: M-METTA-INVOKE-KERNEL [N]

The §07 SOS rules above produce only top-level dispatch transitions.
The actual reduction work is performed by the §06 kernel. The bridge
rule connects the two:

```
       a is one of: a grounded execute (M-CALL-EXEC-OK) requiring kernel scheduling,
                    a query result requiring further kernel reduction (M-CALL-QUERY-MATCH),
                    or a recursive metta() call from §7.5/§7.6/§7.7/§7.8/§7.9
       Construct kernel initial config: C^06_init = ⟨ ⟦⟨⟦a⟧, θ⟩⟧, ε, Σ, μ ⟩    (§6.1.4)
       C^06_init  ⇒*₆  C^06_final           (§06 multistep)
       C^06_final = ⟨ ε, F, Σ′, μ′ ⟩
       Θ_kernel = ⟦(r, θ_r) | r ∈ F⟧        (extract per-finished-frame bindings)
      ────────────────────────────────────────────────────────────── (M-METTA-INVOKE-KERNEL)
       ⟨ a, T, Σ, μ, R ⟩  →ᵗ  ⟨ done, T, Σ′, μ′, R ⊎ Θ_kernel ⟩
```

The bridge rule has two key properties:

1. **Side-effect-stream coherence**: any side effects emitted by the
   kernel multistep `⇒*₆` (per §06's emission rules and §5.6.1 branch
   serialization) appear in the §07-level observable side-effect
   stream in the order produced by the kernel.

2. **Module context propagation**: the kernel multistep MAY mutate
   `μ` via E-IMPORT, E-PRAGMA-SET, or E-MODULE-ENTRY (§6.1.3). The
   §07-level configuration's `μ` is replaced with `μ′` after the
   kernel multistep completes.

The bridge does NOT contribute to the §07 step-count — the
multistep `⇒*₆` is observed as a single top-level reduction. This
preserves the §07 step relation's tractability for bisimilarity proofs
(§19.6 R.2).

### 7.12.1 Bridge correctness [N]

The kernel multistep `C^06_init ⇒*₆ C^06_final` is well-defined for
any input atom `a` because §06's step relation is total on all
configurations whose plan is non-empty (every embedded op has a rule;
non-embedded atoms enter the `eval` rule via the E-EVAL-* family). The
bridge rule therefore always produces a final configuration.

If the kernel multistep does not terminate (e.g., infinite recursion
without a `StackOverflow` trigger), the bridge does not fire and
M-METTA-INVOKE-KERNEL has no instance — the program does not terminate
in the §07 layer either. This is consistent with §19.4: termination
status is observable.

## 7.13 Error taxonomy produced by `metta()` [N]

The following error atoms are produced by the top-level interpreter
(§7.3 to §7.11) but not by the kernel (§06):

| Error                                       | Producing rule(s)                       |
|---------------------------------------------|-----------------------------------------|
| `(Error a (BadType T_exp t_actual))`        | M-CAST-NO-MATCH-ALL, M-CHECK-ARGS-LOOP  |
| `(Error a (BadArgType idx T_exp t_actual))` | M-EXPR-HEAD-BAD-TYPE, M-CHECK-ARGS-LOOP |
| `(Error a IncorrectNumberOfArguments)`      | M-CHECK-ARITY-MISMATCH                  |

The kernel produces:

| Error                                   | When                                              |
|-----------------------------------------|---------------------------------------------------|
| `(Error a StackOverflow)`               | §6.3.3                                            |
| `(Error … NoReturn)`                    | §6.10.2                                           |
| `(Error a <runtime msg>)`               | Grounded op returned `ExecError::Runtime`; §6.4.2 |
| `(Error <atom> "expected: … found: …")` | Shape errors in kernel ops                        |

All surfaced in §C.

## 7.14 Lazy vs. eager summary [N]

The layered picture:

| Layer                        | Default evaluation order                                                                                                          |
|------------------------------|-----------------------------------------------------------------------------------------------------------------------------------|
| Kernel (§06)                 | Normal (arguments substituted unevaluated).                                                                                       |
| Top-level metta              | Applicative (arguments evaluated left-to-right via M-ARGS-EVAL-HEAD).                                                             |
| Meta-type arg in top-level   | Normal (argument passed unevaluated; M-METTA-FAST-TYPE short-circuits).                                                           |
| Grounded-exec args           | Pre-evaluated by the interpreter (M-FUNC-OP-EVAL composes with M-ARGS-EVAL-HEAD before the grounded op's `execute` is called).    |
| Kernel `chain` inside a body | Inner-frame normal-order, then substitution — even if the enclosing function body uses applicative evaluation for its arguments.  |

**Correction [N].** A prior draft listed the grounded-exec row as "As
the grounded op chooses (most eager)". Grounded ops do **not**
choose: M-ARGS-EVAL-HEAD pre-evaluates each argument before
M-CALL-EXEC-OK invokes the op's `execute`. Only the arg type's
meta-type status (§8.6.1, M-METTA-FAST-TYPE) controls whether the
argument is evaluated or passed unevaluated.

The programmer's controls:

- `chain` (§06.6) forces applicative evaluation of a subexpression.
- A function whose argument type is `Atom` (or any meta-type) receives
  its argument unevaluated.
- `quote`/`unquote` (§11.5) provide user-level laziness controls.
- `function`/`return` (§06.10) create a self-contained reduction scope
  that only exits via `return`.

## 7.15 Source reference [I]

| Spec rule(s)                                              | HE function (`lib/src/metta/interpreter.rs`)                |
|-----------------------------------------------------------|-------------------------------------------------------------|
| M-METTA-EMPTY, M-METTA-ERROR                              | `metta_impl` lines 994-1010 (P1 short-circuits)             |
| M-METTA-FAST-TYPE                                         | `metta_impl` lines 1012-1024 (P2/P3 fast paths)             |
| M-METTA-MARKED-EVAL                                       | `metta_impl` lines 1026-1030                                |
| M-METTA-CAST                                              | `metta_impl` lines 1032-1036 → `type_cast` line 1115        |
| M-METTA-DISPATCH-EXPR, M-EXPR-SELF-EVAL                   | `metta_impl` lines 1040-1100 → `check_alternatives` ~1092   |
| M-CAST-MATCH, M-CAST-NO-MATCH-ALL, M-CAST-UNDEFINED       | `type_cast` lines 1115-1170                                 |
| M-EXPR-HEAD-BAD-TYPE, M-EXPR-FUNC-PATH, M-EXPR-RESOLVE    | `interpret_expression` lines 1180-1290                      |
| M-FUNC-OP-EVAL, M-FUNC-RECONSTRUCT                        | `interpret_function` lines 1300-1360                        |
| M-ARGS-EMPTY, M-ARGS-EVAL-HEAD, M-ARGS-CONS               | `interpret_args` lines 1370-1430                            |
| M-TUPLE-EMPTY, M-TUPLE-EVAL-HEAD                          | `interpret_tuple` lines 1440-1490                           |
| M-CALL-* family                                           | `metta_call` + `metta_call_return` lines 1500-1570          |
| M-CHECK-ARITY-MISMATCH, M-CHECK-ARGS-OK, M-CHECK-ARGS-FAIL| `check_if_function_type_is_applicable` lines 1580-1650      |
| M-CHECK-ARGTYPE-DRAW                                      | `check_argument_type` lines 1660-1700                       |
| M-METTA-INVOKE-KERNEL (bridge)                            | scheduling layer at `Metta::run` and `interpret_step`       |

HE source line numbers are approximate; precise pointers are subject
to drift across HE patch releases. The §E.2 reverse index provides
authoritative HE pointers.

## 7.16 Conformance tests [N]

`conformance/T04-kernel/` includes tests for the top-level interpreter
(tests `080-100`):

- M-METTA-DISPATCH-EXPR / M-EXPR-RESOLVE: Error preference (success
  over error).
- M-METTA-CAST: Type-cast of grounded vs symbol vs expression.
- M-METTA-FAST-TYPE: Meta-type argument laziness.
- M-EXPR-FUNC-PATH + M-FUNC-OP-EVAL: Nested function call type
  propagation.
- M-CHECK-ARITY-MISMATCH: IncorrectNumberOfArguments error.
- M-EXPR-SELF-EVAL: Self-evaluation marker introduction (new in
  spec-3.0; tests `T04-kernel/101-104`).
- M-METTA-INVOKE-KERNEL: Bridge to kernel correctness (new in
  spec-3.0; tests `T04-kernel/105-108`).
