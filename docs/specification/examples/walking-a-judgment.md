# Worked Example — Walking a Judgment

This walkthrough takes the **matching judgment**
`a ≈ b ⊣ θ` (`spec/04-matching.md §4.1`) and shows how to
read it forwards (verifying a derivation) and backwards
(deriving a θ from a goal). The matching judgment is the
single most-used judgment shape in the spec; mastering it
unlocks §04, §06, §07 simultaneously.

The conventions referenced below are defined in
[`../03-spec-conventions.md`](../03-spec-conventions.md).

---

## The judgment: `a ≈ b ⊣ θ`

In words: "atom `a` matches atom `b`, producing bindings θ".

Formal type:

```
≈ : Atom × Atom × Bindings → Prop
```

Where `Prop` is a logical proposition (in Rocq's `Prop`
universe; in the spec's prose, simply "holds or does not
hold").

The judgment is **decidable**: for any `a`, `b`, you can
compute the BindingsSet `match(a, b)` (the set of all `θ`
making the judgment hold) — this is the content of §4.5 and
the `mechanization/Matching.v` `match_atoms` function.

---

## Reading forwards (verifying)

Given a tentative derivation, check that it holds.

### Example 1 — Symbol-symbol equality

Claim: `Foo ≈ Foo ⊣ ε` holds.

Look at §4.3.1's rule **M-SYM-SYM-EQ**:

```
   ───────────────────────────────────────────  (M-SYM-SYM-EQ)
         Symbol(s) ≈ Symbol(s') ⊣ empty
              [s = s' as strings]
```

To apply: substitute `s = s' = "Foo"`. Side condition `"Foo"
= "Foo"` holds. No premises. Conclusion: `Foo ≈ Foo ⊣ ε`.
✓ Derivation valid.

### Example 2 — Variable on the right

Claim: `Foo ≈ $x ⊣ {$x ↦ Foo}` holds.

Look at §4.3.1's rule **M-ATOM-VAR**:

```
   ───────────────────────────────────────────  (M-ATOM-VAR)
        Atom(a) ≈ Variable(x) ⊣ { x ↦ a }
              [x ∉ fv(a)]   (occurs check)
```

Apply: `a = Foo`, `x = $x`. Side condition: `$x ∉ fv(Foo)`
holds (the symbol `Foo` has no free variables). Conclusion:
`Foo ≈ $x ⊣ {$x ↦ Foo}`. ✓

### Example 3 — Expression-expression with a variable

Claim: `(Foo $y) ≈ (Foo Bar) ⊣ {$y ↦ Bar}` holds.

Look at §4.3.1's rule **M-EXPR-EXPR**:

```
            n = arity(e₁) = arity(e₂)
            ∀i ∈ {1..n}.   eᵢ⁽¹⁾ ≈ eᵢ⁽²⁾ ⊣ θᵢ
            θ_result ∈ θ₁ ⊕ θ₂ ⊕ … ⊕ θₙ
   ──────────────────────────────────────────────────  (M-EXPR-EXPR)
            Expression(e₁) ≈ Expression(e₂) ⊣ θ_result
```

Apply: `e₁ = (Foo $y)`, `e₂ = (Foo Bar)`. Both have arity
2, so `n = 2`.

Decompose into pairwise sub-derivations:

- `i = 1`: `Foo ≈ Foo ⊣ ε`. Use M-SYM-SYM-EQ. ✓
- `i = 2`: `$y ≈ Bar ⊣ {$y ↦ Bar}`. Use M-VAR-ATOM. ✓

So `θ₁ = ε`, `θ₂ = {$y ↦ Bar}`.

Now apply the merge: `θ_result ∈ θ₁ ⊕ θ₂`.

The merge of an empty bindings with another bindings is
just the other bindings; `θ₁ ⊕ θ₂ = ⟦{$y ↦ Bar}⟧`. So
`θ_result ∈ ⟦{$y ↦ Bar}⟧` means `θ_result = {$y ↦ Bar}`.
✓ Derivation valid.

---

## Reading backwards (deriving)

Given an `a` and `b`, find all `θ` such that `a ≈ b ⊣ θ`
holds.

This is the *algorithm* of `match_atoms`. The 16-pair table
in §4.3.2 enumerates which rule(s) apply to which (kind-of-a,
kind-of-b) pair. Pseudocode-level:

```
match(a, b):
    case (MT(a), MT(b)):
        Symbol+Symbol      → if names equal: return {ε}; else {}
        Variable on either → return {θ ⊕ {var ↦ other}} (occurs-check)
        Expression+Expr    → arity-check, recurse, merge
        Grounded+Anything  → custom matcher protocol (§4.1.1)
        Kind mismatch      → {}
```

Let's apply backwards to a non-trivial pair.

### Example — `($x $x) ≈ (Foo Bar) ⊣ ?`

Both expressions, arity 2, so M-EXPR-EXPR fires.

Decompose:

- `i = 1`: `$x ≈ Foo ⊣ θ₁`. M-VAR-ATOM gives `θ₁ = {$x ↦ Foo}`.
- `i = 2`: `$x ≈ Bar ⊣ θ₂`. M-VAR-ATOM gives `θ₂ = {$x ↦ Bar}`.

Merge premise: `θ_result ∈ θ₁ ⊕ θ₂`.

Now:

- `θ₁ = {$x ↦ Foo}`
- `θ₂ = {$x ↦ Bar}`

Merging two bindings that bind the *same variable* to *different
atoms* (Foo ≠ Bar) produces an *empty* multi-set:

```
{$x ↦ Foo} ⊕ {$x ↦ Bar} = ⟦⟧
```

(The merge fails because the bindings are inconsistent.) So
`θ_result ∈ ⟦⟧` is unsatisfiable; no θ exists.

**Result.** `match(($x $x), (Foo Bar)) = ⟦⟧`. The atoms do
not match, despite their structural similarity.

This is the **occurs-detection-by-merge** behaviour: when a
variable appears multiple times, all its occurrences must
unify against equal sub-atoms.

### Same example with consistent right-hand side

`($x $x) ≈ (Foo Foo) ⊣ ?`

Decompose:

- `i = 1`: `$x ≈ Foo ⊣ {$x ↦ Foo}`.
- `i = 2`: `$x ≈ Foo ⊣ {$x ↦ Foo}`.

Merge: `{$x ↦ Foo} ⊕ {$x ↦ Foo} = ⟦{$x ↦ Foo}⟧` (consistent;
result preserves the binding).

Result: `match(($x $x), (Foo Foo)) = ⟦{$x ↦ Foo}⟧`. Matches.

---

## When the BindingsSet has multiple elements

The result is a multi-set, not a singleton, when **custom
matchers** produce alternatives. From §4.3.3:

```
       MT(a) = Grounded  ∧  a has_custom_match
                θ ∈ custom_match(a, b)
   ────────────────────────────────────────────  (M-GND-CUSTOM-LEFT)
          Grounded(a) ≈ b ⊣ θ
```

Suppose `a` is a custom matcher that matches `b` in two
different ways (e.g., a regex matcher with two alternative
solutions). Then `custom_match(a, b)` returns a 2-element
multi-set, and so does the BindingsSet for `a ≈ b`.

This is the **only** way matching produces multiple
alternatives. Pure structural matching is single-valued.

---

## Connecting to the mechanization

The matching judgment is realised in
`mechanization/Matching.v` as an inductive predicate
`match_atoms`. Each spec rule corresponds to one constructor:

| Spec rule           | Rocq constructor                  |
|---------------------|-----------------------------------|
| M-SYM-SYM-EQ        | `match_atoms_sym_sym_eq`          |
| M-VAR-VAR-SAME      | `match_atoms_var_var_same`        |
| M-VAR-VAR-DISTINCT  | `match_atoms_var_var_distinct`    |
| M-VAR-ATOM          | `match_atoms_var_atom`            |
| M-ATOM-VAR          | `match_atoms_atom_var`            |
| M-EXPR-EXPR         | `match_atoms_expr_expr`           |
| M-GND-CUSTOM-LEFT   | `match_atoms_gnd_custom_left`     |
| M-GND-CUSTOM-RIGHT  | `match_atoms_gnd_custom_right`    |
| M-GND-DEFAULT       | `match_atoms_gnd_default`         |
| (failure rules)     | (no constructor — negation-as-absence) |

A Rocq-mechanized derivation of `Foo ≈ Foo ⊣ ε` is just
`match_atoms_sym_sym_eq` applied to the right arguments.

---

## What to read next

- **Read more rules in §04.** Sections §4.4 (bindings
  extension and merge), §4.5 (BindingsSet), §4.6 (loop
  detection).
- **Apply matching to kernel reduction.** §6.4–§6.7 use
  matching judgments as premises in kernel rules.
- **See matching in the Rocq mechanization.** Go to
  [`../../verification/03-mechanization-tour.md`](../../verification/03-mechanization-tour.md)
  for the file-by-file walkthrough including
  `Matching.v`.
