# §02 — Syntax

## 2.1 Concrete syntax [N]

The concrete syntax of MeTTa is defined by the grammar in Appendix A.
This section provides an abstract view and cross-references the
lexical structure of §01.

A MeTTa **program** is a sequence of top-level **directives**:

```
Program P ::= ε | D ; P
Directive D ::= ! a       (eval directive)
             | a          (add-atom directive)
```

where `a` ranges over atoms (see §03) and `;` here denotes sequencing in
the metalanguage, not the MeTTa comment character.

**Concrete to abstract.** Whitespace and comments between directives are
not part of the abstract syntax. Consecutive whitespace/comment runs
separating directives collapse to a single "end of directive" signal.

### 2.1.1 Parse tree (SyntaxNode) [N, profile-gated]

A conforming parser MAY expose a **two-phase front end**:

```
source text  ⟶  parse tree (SyntaxNode)  ⟶  atom
                (§2.1.1, §A.11)                (§03)
```

The intermediate parse tree preserves every source lexeme, including
whitespace runs, comments, and malformed regions, with byte-range
source locations on every node. Projection to atoms is via a
tokenizer-parameterised function `as_atom` whose behaviour is
specified in §A.11.3.

**Conformance disposition.**

- **Kernel / Core profile:** the parse-tree phase is OPTIONAL. A
  single-phase parser producing atoms directly is conformant.
- **Full profile:** the parser MUST expose the parse tree to editor
  tooling and error reporters via an API whose shape is equivalent
  to HE's `SExprParser::parse_to_syntax_tree`
  (`lib/src/metta/text.rs:413`), returning
  `Result<Option<SyntaxNode>, ParseError>`. The exposed structure
  MUST retain:
  (a) source byte ranges for every node;
  (b) comment and whitespace nodes as first-class siblings of token
      nodes (not merely discarded);
  (c) `ErrorGroup` / `LeftoverText` markers at the point of any
      unrecoverable parse error, with `is_complete = false`.

**Round-trip invariant [N].** For any input source `s` that contains
no tokenizer-driven grounded substitutions, the parse-tree phase
MUST be round-trippable byte-for-byte:

```
reprint(parse_to_syntax_tree(s))  =  s      (byte-identical)
```

This is a stricter requirement than round-trip of atoms (§2.9),
since comments and whitespace are included.

Grounded-atom substitution (tokenizer entries that produce grounded
atoms) MAY break round-trippability, since the resulting atom is not
textually derivable from its parse-tree source.

**Grammar and projection rule.** See §A.11 for the full
`SyntaxNodeType` enum, the `SyntaxNode` record, and the
`as_atom(tokenizer)` projection definition.

**Relationship to §01.7.1.** Error recovery (§01.7.1) can be
implemented by continuing the parse after an error and attaching
an `ErrorGroup` node at the error position; the `is_complete` flag
of the enclosing `ExpressionGroup` is set to `false`. This lets
tooling display editor diagnostics without requiring the parser to
give up on remaining source.

**Rationale [I].** Editor tooling (LSPs, syntax highlighters,
refactoring tools) and error reporters all need access to source
positions preserved across whitespace and comments. The two-phase
parse makes this an explicit contract rather than an implementation
accident.

## 2.2 Abstract syntax [N]

The abstract syntax of atoms is:

```
a, b ::= s                symbol
       | x                variable
       | g                grounded
       | (a₁ … aₙ)        expression with n ≥ 0 children
```

Symbol atoms are uniquely determined by their **name** (an arbitrary
Unicode string). Variable atoms have a **name** and an **optional internal
ID**; equality is by name **and** ID jointly. Expression atoms are ordered
tuples of child atoms; equality is structural.

Grounded atoms have three customizable aspects (§03.5, §18):

1. A *type* atom (which may be any atom, conventionally a symbol).
2. A *matching* behaviour (default: equality of underlying values).
3. Optionally, an *executable* behaviour.

## 2.3 The `!` directive marker [N]

The `!` marker at the start of a top-level atom designates that the atom
is to be **evaluated** by the runner (see §10.2). Without `!`, the atom is
**added** to the current module's space (see §10.1, §10.3).

The marker is position-sensitive. It is recognized only when:

1. The parser is not inside any enclosing expression.
2. It is the first non-whitespace, non-comment character after the end of
   the previous directive (or of the beginning of input).

A `!` inside an expression `(!...)` is not a directive marker; it is a
symbol (or part of one if followed by word-body characters).

### 2.3.1 Layering of `!` recognition [N]

The `!` character is NOT distinguished by the lexer (§01.4): the
lexer treats `!` as an ordinary word-body character and produces a
WORD token or a symbol atom like any other character. The
directive interpretation of `!` is **runner-level** (see §10.2): the
rule fires only when a top-level atom is *exactly* the symbol `!`
(the distinguished `EXEC_SYMBOL`, `lib/src/metta/mod.rs`), after which
the next top-level atom is treated as the eval target. A word token
that merely *begins* with `!` (e.g. `!foo`) is a single ordinary
symbol atom; the runner's `EXEC_SYMBOL` check does not match.

Consequences [N]:

- `!foo` at the top level (no whitespace between `!` and `foo`) parses
  as the **single symbol** `!foo`. The runner does NOT treat it as an
  eval directive; it is added to the space like any other symbol.
  This follows from the §01.4.4 word-token rule (`!` is a regular
  word-body character) and the runner's exact-match dispatch on
  `EXEC_SYMBOL`.
- `! foo` (whitespace between `!` and `foo`) parses as two top-level
  atoms: the symbol `!` followed by the symbol `foo`. The runner sees
  `!`, flips to INTERPRET mode, and evaluates `foo` as the next
  top-level atom.
- `!(foo)` parses as two top-level atoms: the symbol `!` followed by
  the expression `(foo)`. The runner evaluates `(foo)`. No whitespace
  is required between `!` and the opening parenthesis because the
  parenthesis terminates the preceding word token.
- `(!foo)` inside an expression parses as a single expression whose
  sole child is the symbol `!foo` (a WORD token where `!` is a
  regular character). The runner does NOT treat this as a nested
  directive; it is ordinary data.
- `(! foo)` inside an expression parses as an expression with two
  children: the symbol `!` and the symbol `foo`. The runner does
  NOT recurse into nested expressions for eval dispatch; this is
  ordinary data and `!` has no special role inside.
- `(f !g)` inside an expression parses as an expression of two
  children: `f` and `!g` (the latter a single symbol).
- A bare `!` at the top level followed by EOF (no subsequent atom)
  causes the runner to flip to INTERPRET mode and then immediately
  terminate the current run with no results (`lib/src/metta/runner/
  mod.rs`). No atom is added to the space. Programs SHOULD NOT use
  bare `!` without a following atom.

This layering choice mirrors HE's implementation
(`lib/src/metta/text.rs` parses `!` as part of a WORD; the runner in
`lib/src/metta/runner/mod.rs` detects the `!`-headed top-level form
via exact-equality against `EXEC_SYMBOL`).

Cross-reference: conformance tests `T01-lexical/034-bang-prefixed-word`
(verifies `!foo` is a single symbol) and T02-parsing fixtures
covering the cases above.

## 2.4 Top-level and nested atoms [N]

- **Top-level atom.** An atom produced by the parser at depth 0 (no
  enclosing parentheses). Top-level atoms become directives.
- **Nested atom.** An atom produced inside an expression; it is a child
  of that expression.

Only top-level atoms may be prefixed with `!`. A `!` inside an expression
is part of an atom (see §2.3).

## 2.5 Type declarations [N]

A **type declaration** is a top-level add-atom directive whose atom has
the shape `(: a T)`, where `:` is the symbol `:` (`HAS_TYPE_SYMBOL`). It
asserts that atom `a` has type `T` in the current module's space. §08, §10.

**Multiple type declarations** for the same atom are legal: each adds a
separate assertion, and the type system considers all of them when
synthesizing types.

**Subtype declarations** `(:< T U)` (`SUB_TYPE_SYMBOL`) are syntactically
identical to type declarations but use `:<` instead of `:`. See §08.4;
note §B.7 on HE's current handling.

## 2.6 Equation declarations [N]

An **equation declaration** is a top-level add-atom directive whose atom
has the shape `(= head body)`. It asserts a rewrite rule: when the kernel
`eval` instruction is applied to an atom matching `head`, the corresponding
`body` (with substituted variables) is a valid one-step reduction. §06.4,
§10.3.

**Multiple equations with overlapping heads** are legal; they produce
non-deterministic alternatives (see §06).

## 2.7 Well-formedness [N]

The parser accepts all syntactically valid atoms; no further well-formedness
checks are performed at parse time. In particular:

- `(: a T)` with more or fewer than two arguments is syntactically valid;
  it simply does not have a type-declaration effect at the runner level.
- `(= head body extra)` with an extra trailing argument is a legal atom
  but does not constitute an equation declaration.
- `(-> )` with zero children after the arrow is legal (it is the unit type
  `UNIT_TYPE`); its use as a function type is degenerate but permitted.

## 2.8 Variable scope at parse time [N]

**At parse time, variables are not renamed.** The parser produces a
VariableAtom with the token name and ID = 0 for every `$name` occurrence.

Variable uniqueness (per-expression-scope freshness) is a **runtime**
property introduced by the interpreter at evaluation steps that cross
stack frames (see §06.3 and §04.8). Two occurrences of `$x` within the
same top-level atom are the same variable; two occurrences in different
top-level atoms start out structurally equal and diverge when the
interpreter renames them freshly.

## 2.9 Pretty-printing [N]

The canonical pretty-printed form of an atom `a`, written `print(a)`, is:

- Symbol `s`: its name.
- Variable `x`: `$` followed by the name, followed by `#ID` iff ID > 0.
  **[N]** The exact form is `$<name>#<decimal-ID>` for ID > 0 and
  `$<name>` for ID = 0 (no trailing `#`). This form is canonical and
  every conforming implementation MUST print identical text for
  variables of identical `(name, ID)`.
- Expression `(a₁ … aₙ)`: `(` + `print(a₁)` + ... + ` ` + `print(aₙ)` + `)`,
  with single spaces between children, no trailing space, and no extra
  whitespace inside the parens.
- Grounded `g`: implementation-defined, via the grounded atom's
  `Display` method (§18). The default for integer is decimal digits
  (with `-` prefix for negatives); for float is decimal with a point;
  for string is the original double-quoted form with escapes re-applied
  so that the printed form is a valid string literal.

Pretty-printing is **not reversible** via the standard source parser
in general because (a) the standard source parser rejects `#` in
variable names (§3.3 "Name restrictions"), and (b) grounded atom
`Display` may elide information. However:

- **[N] Variable round-trip via `parse_name`.** For every variable `x`
  with ID ≥ 0, `VariableAtom::parse_name(print(x)) = x` in the sense
  of `(name, ID)` equality (§3.3 "Name parsing via `parse_name`").
  That is, the display form of a variable is round-trippable through
  the `parse_name` API even when ID > 0, even though it is not
  round-trippable through the standard source parser.
- **[N] Expression round-trip.** For an expression `e` all of whose
  leaves are Symbols, round-trippable-Display grounded atoms, or
  Variables with ID = 0, `parse(print(e)) = e` in the sense of
  structural equality (§3.8).
- **[I] Rationale.** Bisimilarity checks that serialize atoms or
  bindings across process boundaries (e.g., the C-API atom-to-string
  bridge, α-equivalence comparison harnesses, conformance tooling)
  rely on the `parse_name`-level round-trip for variables with ID > 0.
  Without the round-trip guarantee, two conforming implementations
  could diverge on the exact display form of fresh variables and
  break cross-impl tooling. The standard source parser's rejection of
  `#` in names (§3.3) remains unchanged — user-authored source cannot
  use `#` in a variable name.

## 2.10 Examples [I]

```
; a complete MeTTa program
(: +  (-> Number Number Number))
(= (fac 0) 1)
(= (fac $n) (* $n (fac (- $n 1))))
!(fac 5)
```

Parse produces five directives, in order:

1. Add-atom `(: + (-> Number Number Number))` (a type declaration).
2. Add-atom `(= (fac 0) 1)` (an equation).
3. Add-atom `(= (fac $n) (* $n (fac (- $n 1))))` (an equation).
4. Eval `(fac 5)` — produces results when run.

## 2.11 Source reference [I]

- HE parser: `lib/src/metta/text.rs`, `SExprParser::parse`.
- HE top-level runner dispatch: `lib/src/metta/runner/mod.rs`, around
  the `Metta::run` and `RunContext::run_in_context` functions, handles
  the `!`-detection logic.

## 2.12 Conformance tests [N]

See `conformance/T02-parsing/`. Covers:

- Program parsing with mixed directives.
- `!` placement (at directive, inside expr, inside word).
- `(: a T)` recognition as type declaration.
- `(= head body)` recognition as equation.
- Nested expressions of arbitrary depth.
- Empty expression `()`.
- Whitespace and comment insensitivity at separating positions.
