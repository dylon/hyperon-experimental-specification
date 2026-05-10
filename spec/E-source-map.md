# Appendix E — Source Cross-Reference

**Informative.** This appendix maps each normative section of the spec
to the corresponding MeTTa HE source files. Implementations derived
from the spec alone do not need this mapping; it is provided for
readers porting from HE and for future HE contributors seeking to
locate the code behind a specified behaviour.

The HE code base version targeted is commit `3f76dc46`, corresponding
to HE release `0.2.10`.

## E.1 Spec → HE file mapping

| Spec section          | HE file(s)                                                              | Primary function(s)                                                                                                                                                                              |
|-----------------------|-------------------------------------------------------------------------|--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| §01 Lexical           | `lib/src/metta/text.rs`                                                 | `Tokenizer`, `SExprParser`, `parse_to_syntax_tree`                                                                                                                                               |
| §02 Syntax            | `lib/src/metta/text.rs` + `lib/src/metta/runner/mod.rs`                 | `SExprParser::parse`, `Metta::run`                                                                                                                                                               |
| §03 Atoms             | `hyperon-atom/src/lib.rs`                                               | `SymbolAtom`, `VariableAtom`, `ExpressionAtom`, `Grounded`                                                                                                                                       |
| §04 Matching          | `hyperon-atom/src/matcher.rs`                                           | `match_atoms`, `Bindings::merge`, `has_loops`, `narrow_vars`                                                                                                                                     |
| §05 Spaces            | `hyperon-space/src/lib.rs` + `lib/src/space/grounding/mod.rs`           | `Space`, `SpaceMut`, `GroundingSpace`, `DynSpace`                                                                                                                                                |
| §06 Kernel            | `lib/src/metta/interpreter.rs`                                          | `interpret_step`, `interpret_stack`, `eval`, `chain`, `unify`, `cons_atom`, `decons_atom`, `function_ret`, `collapse_bind`, `superpose_bind`, `metta_sym`, `context_space`, `call_native_symbol` |
| §07 Interpreter       | `lib/src/metta/interpreter.rs` (`metta_impl`)                           | `metta_impl`, `interpret_expression`, `interpret_function`, `interpret_tuple`, `interpret_args`, `type_cast`, `metta_call`, `check_if_function_type_is_applicable`, `check_argument_type`        |
| §08 Types             | `lib/src/metta/types.rs`                                                | `get_atom_types`, `check_type`, `validate_atom`, `match_reducted_types`, `is_func`                                                                                                               |
| §09 Modules           | `lib/src/metta/runner/modules/` + `lib/src/space/module.rs`             | `MettaMod`, `ModuleSpace`                                                                                                                                                                        |
| §10 Runner            | `lib/src/metta/runner/mod.rs`                                           | `Metta`, `RunContext`, `Metta::run`                                                                                                                                                              |
| §11 Stdlib core       | `lib/src/metta/runner/stdlib/core.rs` + `stdlib.metta`                  | `IfEqualOp`, `SealedOp`, `EqualOp`, etc.                                                                                                                                                         |
| §12 Stdlib atoms      | `lib/src/metta/runner/stdlib/atom.rs` + `stdlib.metta`                  | `UniqueAtomOp`, `UnionAtomOp`, `SizeAtomOp`, etc.                                                                                                                                                |
| §13 Stdlib arithmetic | `lib/src/metta/runner/stdlib/arithmetics.rs` + `math.rs`                | `SumOp`, `SubOp`, `MulOp`, `DivOp`, `LessOp`, etc.                                                                                                                                               |
| §14 Stdlib space      | `lib/src/metta/runner/stdlib/space.rs`                                  | `NewSpaceOp`, `AddAtomOp`, `RemoveAtomOp`, `MatchOp`, `GetAtomsOp`                                                                                                                               |
| §15 Stdlib debug      | `lib/src/metta/runner/stdlib/debug.rs` + `stdlib.metta`                 | `TraceOp`, `PrintAlternativesOp`, `AlphaEqOp`                                                                                                                                                    |
| §16 Stdlib strings    | `lib/src/metta/runner/stdlib/string.rs`                                 | `PrintlnOp`, `FormatArgsOp`, `sort_strings`                                                                                                                                                      |
| §17 Builtin modules   | `lib/src/metta/runner/builtin_mods/{random,fileio,json,das,catalog}.rs` | Grounded ops per module                                                                                                                                                                          |
| §18 Grounded FFI      | `hyperon-atom/src/lib.rs` + `hyperon-atom/src/gnd/`                     | `Grounded` trait, `AutoGrounded`, `CustomGrounded`                                                                                                                                               |
| §21 Concurrency       | — (no HE source; HE 0.2.10 is sub-profile ST)                           | A successor implementation built on `Arc<RwLock<>>` over `DynSpace` (`hyperon-space/src/lib.rs`) would be the first reference at sub-profile MT-Shared. Primitives `spawn!` etc. unimplemented in HE. |
| §A BNF                | `docs/metta.md` §"S-expression grammar" (superseded)                    | —                                                                                                                                                                                                |
| §B Symbols            | `lib/src/metta/mod.rs`                                                  | Symbol constants                                                                                                                                                                                 |
| §C Errors             | `lib/src/metta/mod.rs` (error constructors) + various op files          | `error_atom`, `error_msg`                                                                                                                                                                        |
| §D Metamath           | — (no direct source)                                                    | —                                                                                                                                                                                                |
| §F Glossary           | — (no direct source)                                                    | —                                                                                                                                                                                                |

## E.2 Selected function-to-section index (reverse) [I]

For a reader with a specific HE function in mind, these are the
governing spec sections:

| HE function                                                     | Spec section                          |
|-----------------------------------------------------------------|---------------------------------------|
| `interpret_step`                                                | §06.3                                 |
| `interpret_stack`                                               | §06.3 dispatch                        |
| `eval_impl`                                                     | §06.4                                 |
| `eval_result`                                                   | §06.4 (wrapper for function-wrapping) |
| `chain` + `chain_to_stack` + `chain_ret`                        | §06.6                                 |
| `function_to_stack` + `function_ret`                            | §06.10                                |
| `collapse_bind` + `collapse_bind_ret`                           | §06.11                                |
| `superpose_bind`                                                | §06.12                                |
| `unify` + `unify_to_stack`                                      | §06.7                                 |
| `cons_atom` + `decons_atom`                                     | §06.8, §06.9                          |
| `metta_sym` + `metta_impl`                                      | §06.13, §07                           |
| `context_space`                                                 | §06.15                                |
| `call_native_symbol` + `call_native_atom`                       | §06.14                                |
| `atom_to_stack`                                                 | §06.3                                 |
| `match_atoms`                                                   | §04.3                                 |
| `match_atoms_recursively`                                       | §04.9                                 |
| `Bindings::merge`                                               | §04.4.3                               |
| `Bindings::add_var_binding`                                     | §04.4.1                               |
| `Bindings::add_var_equality`                                    | §04.4.2                               |
| `Bindings::resolve`                                             | §04.2.3                               |
| `Bindings::narrow_vars`                                         | §04.7                                 |
| `Bindings::has_loops`                                           | §04.6                                 |
| `apply_bindings_to_atom`                                        | §03.11                                |
| `get_atom_types`                                                | §08.7                                 |
| `check_type`                                                    | §08.10.1                              |
| `validate_atom`                                                 | §08.10.2                              |
| `match_reducted_types`                                          | §08.4                                 |
| `is_func`                                                       | §08.3.1                               |
| `GroundingSpace::query` + `::single_query` + `complex_query`    | §05.3                                 |
| `GroundingSpace::add`                                           | §05.6                                 |
| `GroundingSpace::remove`                                        | §05.6                                 |
| `DynSpace::new`                                                 | §05.5                                 |
| `Tokenizer::register_token`                                     | §01.6.1                               |
| `Tokenizer::find_token`                                         | §01.6.2                               |
| `SExprParser::parse`                                            | §01 + §02                             |
| `parse_comment`, `parse_string`, `parse_variable`, `parse_word` | §01.3, §01.4.2, §01.4.3, §01.4.4      |
| `parse_2_digit_radix_char`, `parse_unicode_sequence`            | §01.4.2                               |

## E.3 Constant source [I]

Spec section §B.1 (kernel instruction symbols), §B.2 (type-level), and
other constants derive from:

- `lib/src/metta/mod.rs` — `EQUAL_SYMBOL`, `HAS_TYPE_SYMBOL`,
  `ARROW_SYMBOL`, `EVAL_SYMBOL`, `CHAIN_SYMBOL`, `UNIFY_SYMBOL`, etc.
- `lib/src/metta/mod.rs` lines 13–51 (meta-type and special constants).

## E.4 Stdlib MeTTa definitions [I]

Every MeTTa-defined stdlib op in §11, §12, §15 is sourced from:

- `lib/src/metta/runner/stdlib/stdlib.metta`

When the spec quotes an elaboration verbatim, it is copied from this
file. Changes to this file in HE would require a spec patch to track.

## E.5 Tokenizer entries [I]

The default tokenizer entries of §01.6.4 are registered in:

- `lib/src/metta/runner/stdlib/mod.rs` (register_* functions).
- `lib/src/metta/runner/stdlib/arithmetics.rs` (number literal regex).
- `lib/src/metta/runner/stdlib/string.rs` (string literal regex).

## E.6 Random, FileIO, JSON, DAS, Catalog [I]

Each built-in module's operations are implemented in a single file:

- `lib/src/metta/runner/builtin_mods/random.rs`
- `lib/src/metta/runner/builtin_mods/fileio.rs`
- `lib/src/metta/runner/builtin_mods/json.rs`
- `lib/src/metta/runner/builtin_mods/das.rs`
- `lib/src/metta/runner/builtin_mods/catalog.rs`

## E.7 Test files for quotation [I]

Normative examples in the spec are drawn from tests in:

- `lib/tests/metta.rs` — integration tests.
- `lib/tests/test_stdlib.metta` — stdlib tests (MeTTa source).
- `lib/tests/types.rs` — type tests.

## E.8 Python bindings [I]

The Python bindings in `python/hyperon/` are NOT normative. They
wrap the Rust HE API; correctness is an HE responsibility. Python
API is a convenience layer, not part of this spec.

## E.9 HE-vs-spec discrepancies [I]

At the time of writing, the following are known discrepancies between
this spec and HE behaviour at commit `3f76dc46`. The appendix splits
them into three classes:

- **§E.9.1** — items resolved on the spec side; no HE-side action
  required.
- **§E.9.2** — open HE bugs where the spec is correct; implementation
  guidance is provided for HE 0.2.10 users. Conforming implementations
  must match the spec; HE's current behaviour is tracked as an upstream
  gap.
- **§E.9.3** — sub-profile declaration: HE is sub-profile ST and
  therefore does not implement the §21 concurrency primitives.

### E.9.1 Resolved in spec (no HE-side action required)

**From spec-1.3 (2026-04-23):**

- **`cons-atom` return type** (§11.0, §06.8). Prior spec table
  declared the stdlib re-declaration's return type as `Expression`,
  disagreeing with the kernel signature `Atom`. Spec-1.3 corrects
  the table to match HE and the kernel.
- **`is_func` minimum arity** (§08.3.1). HE's implementation
  requires `expr.children().len() > 1` (i.e., at least an arrow
  symbol and a return type); the spec now states this explicitly.
  The degenerate form `(->)` is the unit type, not an arrow type.
- **Custom-matcher protocol** (§04.1.1). Signature, dispatch rule,
  and determinism clause formalised; HE's asymmetric left-first
  dispatch is now normative.
- **`match_types` algorithm** (§08.5.0). HE's
  `replace_undefined_types` strategy codified as an algorithm;
  observable BindingsSet is normative, but implementations MAY use
  any equivalent mechanism. Grounded wildcard atom's role in the
  algorithm explicitly specified.
- **SUB-ARROW conformance disposition** (§08.4). Spec-1.3 promotes
  SUB-ARROW to a profile-dependent requirement: optional at
  Kernel/Core, required at Full. HE remains Kernel/Core-conforming.
- **BindingsSet multi-set contract** (§04.5.3). Multiplicity is
  observable through `collapse-bind`; dedup rules normative.
- **Frame depth and stack overflow timing** (§06.3.3).
  "Frame depth" formally defined as the parent-chain length; the
  check fires BEFORE a `metta` step that would exceed the limit;
  `max_stack_depth = 0` means unbounded (not zero-depth-allowed).
- **Special control atoms as data values** (§06.2.1). Empty,
  NotReducible, (), and Error atoms are ordinary atoms with
  position-specific behaviours; pattern-matching, space membership,
  and argument passing are fully observable.
- **Variable ID contract** (§03.3). ID = 0 reserved for parser
  output; fresh IDs strictly positive; shared-ID preservation
  algorithm pseudocoded.
- **Type-variable freshness** (§08.7.2). Shared-ID preservation
  within a single `get_atom_types` return; fresh IDs across calls.
- **Multi-alternative type synthesis** (§08.7.6). Combinatorial
  enumeration; error-preferring resolution rule.
- **Unknown-escape disposition** (§01.4.2). Strict-reject or
  preserve-literally; both conforming. Prior spec text incorrectly
  declared unknown escapes a mandatory syntax error.
- **Bare `$` sigil** (§01.4.3). Now normatively legal.
- **Numeric literal grammar** (§01.6.5). Explicit regexes;
  `Inf`/`NaN`/hex/octal/binary NOT source-parseable.
- **Parse error recovery** (§01.7.1). Stop-on-first vs
  best-effort; both conforming.
- **`!` directive layering** (§02.3.1, §10.4.1). Not lexer-level;
  recognised at parser/runner level only.
- **Display contract** (§18.4.5). Round-trippability and sentinel
  form for non-round-trippable atoms.
- **Cross-host-type grounded equality** (§18.6). Serializer-based
  fallback now normative for interop.
- **3-element vs 4-element error shape decision rule** (§C.1.1).
  Code atoms MUST be symbols; use 4-element form when a code exists.
- **ServiceNotAvailable / ServiceNotRegistered error codes**
  (§C.7e, §C.7f) promoted from table entries to dedicated
  subsections.
- **Integer overflow disposition** (§C.7g). Silent two's-complement
  wrapping; no Error atom.
- **NaN/Inf arithmetic and comparison tables** (§13.5.1, §13.5.2).
- **Tokenizer reverse-order lookup** (§01.6.1) rewritten for
  clarity; tie-breaking (§01.6.3a) explicit.
- **Module relative path resolution** (§09.2.1a). Examples and
  rationale: bare names → catalog; `self:` → relative.
- **Module cycle detection as a user-visible error** (§09.2.1b).
  Error atom form documented.

**Resolved / clarified in earlier spec revisions:**

- **`:<` subtype handling** (§08.4). HE's `query_super_types`
  (`types.rs:41–47`) DOES act on `(:< X Y)` declarations. Rule
  SUB-DECL is therefore normative (not optional). Prior prose
  describing it as optional has been removed.
- **`SUB-ATOM`** (§08.4). The prior draft's rule "`T <: Atom`" has
  been restated as the meta-type check SUB-ATOM-META, matching
  `check_meta_type` (`types.rs:615`). It is a type-check rule, not a
  subtyping edge.
- **`TMATCH-ATOM` / `TMATCH-ATOM-R`** (§08.5.1). These rules claimed
  `Atom` was a type-matching wildcard. HE does not implement
  `replace_atom_types`; `Atom` is matched structurally. The rules have
  been removed. Implementations that additionally recognise `Atom` as
  a wildcard are conservatively compatible.

**Spec-permitted implementation freedom (unchanged):**

1. **`apply_bindings_to_atom` in `unify`.** Spec §06.7.1 notes HE does
   NOT apply bindings to the atom before matching; the spec permits
   but does not require it. HE's behaviour is conforming.

2. **Stack-overflow check granularity.** Spec §06.3.3 says the check
   fires at `(metta …)` boundaries. HE implements this precisely;
   other implementations may check at every kernel step without
   breaking conformance, provided the StackOverflow error surfaces
   at a deterministic point.

**From spec-2.1 (2026-04-23):**

- **(D) `interpreter-error` pragma never existed.** An earlier draft
  of this spec referenced it. HE's actual pragmas are
  `max-stack-depth`, `interpreter`, and `type-check` (see §9.8). Spec
  fixed.
- **(E) `register-module!` 4-argument form does not exist.** An
  earlier draft described a 4-argument form. HE's `register-module!`
  takes a single filesystem path. Spec fixed.
- **(F) `git-module!` does not accept branch/tag arguments.** HE's
  implementation takes only a URL and extracts the module name from
  it (`lib/src/metta/runner/stdlib/package.rs:84–111`). Aligned in
  spec-2.1: §9.13's normative signature accepts only `(git-module!
  URL LOCAL)`; a 4-argument form `(git-module! URL BRANCH TAG LOCAL)`
  is reserved as a future extension (see §9.13 Future extension
  note).
- **(H) `trace!` / `println!` / `print-alternatives!` signatures.**
  HE's signatures use `%Undefined%` and meta-type `Atom` marker
  positions rather than the `String`/`$t` forms of an earlier spec
  draft. Spec fixed to match HE exactly.
- **(I) `Number::eq` cross-variant promotion.** HE's `Number` equality
  promotes `Integer(n)` ≡ `Float(n as f64)` when exact. This is
  behavioural, not a bug, but was previously unstated. Spec updated
  to normative.
- **(J) Parse-error continue mode.** Earlier spec draft hinted at a
  "continue" recovery mode. HE implements only the halt path
  (`TERMINATE`). Spec fixed.

**From spec-2.2 (2026-04-25):**

- **`!foo` at top level is a single symbol.** §2.3.1 previously
  claimed `!foo` parses as two atoms (`!`, `foo`). HE's lexer
  treats `!` as an ordinary word-body character (`text.rs:638-652`)
  and the runner's `EXEC_SYMBOL` check is an exact-equality match
  on `!`. `!foo` is therefore a single symbol atom added to the
  space. Spec §2.3.1 rewritten in spec-2.2 with the complete
  dispatch table.
- **Unknown-escape disposition reversed description.** §1.4.2
  previously asserted "HE preserves unknown escapes literally". HE
  actually REJECTS them with "Invalid escape sequence"
  (`text.rs:572-574`). Spec informative note corrected.
- **Variable tokens do NOT terminate on `;`.** §A.4's
  `var-body-char` previously excluded `;`. HE's
  `parse_variable` (`text.rs:659-668`) does NOT terminate on `;`,
  so `$foo;bar` is a single variable. Spec EBNF corrected.
- **Parse recovery is stop-on-first-error, not best-effort.**
  §1.7.1 previously described HE as doing best-effort recovery.
  HE's `parse_leftovers` eats to EOF on the first lexical error
  (`text.rs:466-470`). Spec informative note corrected.
- **`&self` added to default tokenizer entries.** §1.6.4 previously
  omitted `&self` from the list; now listed with pointer to §14.6.
- **`match_types` recognises `Atom` as a wildcard on the
  interpreter path.** §8.5.1 previously removed TMATCH-ATOM-LEFT /
  TMATCH-ATOM-RIGHT on the grounds that HE didn't implement them.
  HE does — at the interpreter-level `match_types`
  (`interpreter.rs:1053-1077`) but not at the atom-level
  `match_reducted_types` (`types.rs:563-578`). The two paths are
  distinguished in spec-2.2 §8.5.0a/b; the rules are reinstated
  on the interpreter path.
- **`type_cast` absent-type rule.** §7.3 previously said an empty
  `get_atom_types` return produces an empty success list. HE's
  `get_atom_types` never returns empty (falls back to
  `[%Undefined%]`), and `match_types` with `%Undefined%`
  succeeds, so the observable behaviour is a singleton success.
  Spec §7.3 rewritten.
- **Frame-exit narrowing uses `apply_bindings_to_atom_and_retain`,
  not `narrow_vars`.** §6.3.2 previously said frame exit uses
  `apply_bindings` + restriction (equivalent to `narrow_vars` +
  `apply_bindings`). HE uses a combined in-place op
  (`matcher.rs:693-745`) that substitutes values of dropped
  variables into the propagated atom and renames references. The
  two formulations are observably distinct; §4.7a adds the combined
  op as normative and §6.3.2 is rewritten.
- **`chain` propagates vars upward at completion.** §6.6.3 did not
  describe the `prev.vars.insert_all(self.vars)` step at
  `chain_ret`. spec-2.2 adds E-CHAIN-VAR-PROPAGATE as §6.6.2a.
- **`evalc` does not rebind `(context-space)`.** §6.5 and §G.3.2
  / §G.3.10 previously modelled `evalc` with a `with_cur(S)`
  wrapper. HE only uses `S` for the E-EVAL-QUERY space lookup;
  `(context-space)` inside the body returns the outer `Σ`. Spec
  corrected.
- **`validate_atom` is universal, not existential.** §8.10.2
  corrected from "at least one well-typed interpretation" to "all
  synthesized types are valid".
- **C FFI `gnd_t` and `display` signatures.** §18.13.1 previously
  declared `display` with a callback-and-ctx pattern; HE uses a
  buffer-and-length API (`c/src/atom.rs:590`). §18.13.2 previously
  declared `gnd_t.typ` as `atom_t *`; HE embeds `atom_t` by value
  (`c/src/atom.rs:609-616`). Spec corrected in spec-2.2.
- **Bare-name module resolution is relative-first.** §9.2.1a
  previously claimed bare names resolve to the catalog namespace.
  HE's `normalize_relative_module_name`
  (`mod_names.rs:87-104`) resolves bare names as relative paths
  first, with catalog lookup as fallback. Spec table rewritten.
- **ModuleLoader trait signatures updated.** §9.4.1 and §9.4.2
  previously reflected an older trait shape. spec-2.2 regenerates
  from current HE source including `Debug + Send + Sync`
  supertrait, borrowed `PkgInfo` return, `Result<Resource, String>`
  return for `get_resource`, `pkg_mgmt` feature gate on `prepare`,
  and `Resource` enum.
- **stdlib/corelib duality is conditional.** §9.10.1 previously
  described the split as unconditional. HE's `Metta::new()`
  aliases `stdlib = corelib`; the MeTTa helper layer loads only
  when a separate stdlib loader is supplied (e.g., the Python
  binding). Spec §9.10.1 extended with the precondition.
- **`== false` on type mismatch.** §11.6 previously said cross-type
  `==` produces `(Error … ==)`. HE returns `False`. Spec corrected.
- **DAS ops have concrete arity and signatures.** §17.4 previously
  listed DAS ops in a summary table. spec-2.2 expands each op with
  arity, signature, errors, and example following §0.11's template.

**From spec-2.3 (2026-04-26):**

- **`representative(y, V, θ)` formally defined.** §4.7a.0 added.
  The auxiliary was referenced in §4.7a pseudocode without a
  definition; spec-2.3 supplies a normative definition derived from
  HE's `rename_var` at `hyperon-atom/src/matcher.rs:748-759`.
  Iteration order among class members is non-observable per §19.2.
- **`type_cast` pseudocode type annotations.** §7.3 pseudocode
  clarified: `match_types` returns a BindingsSet whose iteration
  element is a `Bindings` (renamed `m`→`θ'`, `matches`→`match_set`);
  implementations MUST NOT collapse the multi-set.
- **Variable ID exhaustion policy.** §3.3.1 added. ID counter MUST
  be ≥ 64-bit; on saturation, implementations MUST abort or widen,
  never silently reuse. HE's `AtomicUsize` at
  `hyperon-atom/src/lib.rs:222` wraps on saturation; tracked as
  new HE bug (T) below.
- **Module context `μ` schema.** §6.1.3 added with the formal
  record `⟦ module_id, tokenizer, pragma_table, space_ref,
  import_chain ⟧`. §6.1.3 "Initial and final configurations"
  renumbered to §6.1.4.
- **Intra-directive branch serialization under ST.** §5.6.1 added.
  Non-deterministic branches within a single directive MUST NOT
  interleave mutations on the same space under sub-profile ST.
  §19.1.3 cross-reference updated.
- **Variable Display `$name#ID` round-trip.** §2.9 tightened.
  `VariableAtom::parse_name` round-trip is now normative for all
  ID ≥ 0; the standard source parser's rejection of `#` in names
  (§3.3) is unchanged.
- **Free-variable recursion into grounded atoms.** §4.5a added
  with `fv` and `fv_gnd` definitions. `has_loops`, `narrow_vars`,
  `apply_bindings_to_atom_and_retain`, and the `vars`-update
  rules MUST recurse via `fv_gnd`; skipping the recursion could
  leave dangling references in propagated `collapse-bind` output.
- **Custom-matcher determinism equivalence.** §4.1.1 and §4.3.3
  now define "same inputs" as structural (`eq_gnd`) on receiver
  plus α-equivalence on partner; matchers keyed on variable IDs
  are non-conforming.
- **BNF token-vs-atom disambiguation.** §A.3 renames `GROUNDED`
  to `GROUNDED-ATOM`, `SYMBOL` to `SYMBOL-ATOM`, and adds a
  clarifying note on the grammar's non-context-free nature.
- **`Variable` glossary split.** §F now has separate entries for
  `Variable (atom kind)` and `Variable (meta-type)`.
- **§0.5.3 judgment key extended.** Added `≡α`, the `∈` merge
  premise form, `[failure]` convention, and the left-associative
  merge-fold rule.

### E.9.2 Open HE bugs; spec-correct (implementation guidance)

The spec is authoritative; HE 0.2.10's current behaviour is divergent.
Conforming implementations must match the spec. For each, HE's
behaviour is described together with guidance for programmers relying
on HE 0.2.10.

- **(A) `file-write!` panics on OS failure.**
  `lib/src/metta/runner/builtin_mods/fileio.rs:182` uses
  `.expect("Failed to write file")`. Conforming implementations MUST
  surface write errors as `(Error (file-write! …) <msg>)`. Preferred
  HE fix: `?` propagation of `write()`'s `Result` into
  `ExecError::from(format!(…))`.
  *Implementation guidance for HE users:* Until the upstream fix
  lands, HE programs using `file-write!` in fallible I/O paths MUST
  wrap the call through an OS-level pre-check (file writability, disk
  space) or run under a supervisor that catches process panics. The
  spec requires `(Error (file-write! …) <msg>)` from a conformant
  implementation; HE 0.2.10 panics instead.

- **(B) `file-seek!` silently discards errors.** Same file, line 191:
  `let _ = filehandle.seek(…)`. Conforming implementations MUST
  surface seek errors. Preferred HE fix: same as (A).
  *Implementation guidance for HE users:* HE silently discards
  `file-seek!` errors. Portable code MUST NOT rely on seek-failure
  detection through this function on HE. Use an out-of-band
  positional check (e.g., subsequent `file-read-exact!` with a length
  check).

- **(C) `reset-random-generator` return-type uses `UNIT_ATOM` instead
  of `UNIT_TYPE`.** `lib/src/metta/runner/builtin_mods/random.rs:119`.
  Minor signature typo; return type is not consulted through the
  applicative call path. Preferred HE fix: change `UNIT_ATOM` to
  `UNIT_TYPE` for parallelism with `set-random-seed`.
  *Implementation guidance for HE users:* Purely cosmetic in HE
  0.2.10 — the wrong type atom is never consulted. Conformance tests
  inspecting the registered type of `reset-random-generator` SHOULD
  tolerate both `UNIT_ATOM` and `UNIT_TYPE` until HE is patched (via
  an explicit `expected_failures` entry in T06-stdlib, per §20.4).

- **(G) Circular-import detection is unimplemented.**
  `lib/src/metta/runner/pkg_mgmt/catalog.rs:35` TODO. Spec requires
  cycle detection for conformance (§9.3). Conforming non-HE
  implementations MUST raise `(Error (import! …) CircularImport)`
  (§C.7h). Preferred HE fix: implement cycle detection at catalog
  resolution time.
  *Implementation guidance for HE users:* HE users MUST NOT construct
  circular import graphs. A cycle either hangs the module loader or
  exhausts the Rust stack. Until fixed in HE, test suites targeting
  HE SHOULD omit cycle cases or document them as `expected_failures`
  (§20.4).

- **(K) `ErrorDescription` is never declared as a type.** HE's
  `lib/src/metta/runner/stdlib/stdlib.metta` uses `ErrorDescription`
  as the codomain of error-constructor signatures at lines 21
  (`(: BadType (-> Type Type ErrorDescription))`), 30
  (`(: BadArgType (-> Number Type Type ErrorDescription))`), and 32
  (`(: IncorrectNumberOfArguments ErrorDescription)`), yet the file
  contains no `(: ErrorDescription Type)` declaration — a symmetric
  pair to the `(: ErrorType Type)` at line 10 and
  `(: SpaceType Type)` at line 13 would be expected. The spec
  requires the declaration (§C.10, §8.1b). Preferred HE fix: insert
  `(: ErrorDescription Type)` near the top of `stdlib.metta` (after
  line 13).
  *Implementation guidance for HE users:* HE's stdlib.metta omits
  the declaration. Programs that explicitly type-check error-
  constructor declarations MAY see a missing-type error on HE.
  Portable code SHOULD NOT rely on `(get-type ErrorDescription)`
  being visible; a conformant implementation returns `Type`, HE
  0.2.10 returns `%Undefined%`. The spec requires the declaration
  (§C.10).

- **(M) `pragma!` does not validate non-`max-stack-depth` keys.**
  HE 0.2.10's `PragmaOp`
  (`lib/src/metta/runner/stdlib/core.rs:17-57`) implements only the
  `max-stack-depth` negative-value check. `(pragma! sub-profile
  MT-Shared)` on a manifest declaring `ST` succeeds silently,
  contrary to §9.8.1's `SubProfileManifestConflict` requirement
  (§C.7h). Similarly, `(pragma! interpreter <bogus>)` and
  `(pragma! type-check <bogus>)` are accepted silently. Preferred
  HE fix: extend `PragmaOp` to validate all four declared keys.
  *Implementation guidance for HE users:* Conformance test
  `T08-concurrency/112-sub-profile-pragma-conflict` is marked
  `expected_failures` against HE 0.2.10 until the fix lands.

- **(N) DAS emits 3-element errors with message-prefix codes.**
  `lib/src/metta/runner/builtin_mods/das.rs:306-320` uses
  `ExecError::Runtime(format!("ServiceNotAvailable: {}",
  service_name))` and similar for `ServiceNotRegistered`. The spec
  prefers 4-element code-atom forms
  `(Error <call> ServiceNotAvailable)`
  / `(Error <call> ServiceNotRegistered)` (§C.7e, §C.7f). HE's
  3-element form is conforming under the permissive mode of §C.1.1
  (implementations MAY choose either form) but portable tests
  targeting HE must match the message text rather than the code
  atom. Preferred HE fix: refactor the DAS op execute paths to
  return `Vec<Atom>` with explicit 4-element error atoms.

- **(O) `index-atom` treats negative indices as out-of-bounds,
  not wrap-around.**
  `lib/src/metta/runner/stdlib/atom.rs:280` casts `Number::Integer`
  to `usize` via `as usize`; for negative `i64` this yields a huge
  `usize`, failing the bounds check with "Index is out of bounds".
  The spec aligns with HE's current behaviour (§12.4 T1.6); a
  future wrap-around semantics would be a MINOR-bump addition.
  *Implementation guidance for HE users:* Programs wanting wrap-
  around semantics MUST compute `(size-atom E) + i` themselves.

- **(P) `get-type` returns the symbol `Empty` for the no-valid-type
  case, not `()`.**
  `lib/src/metta/runner/stdlib/atom.rs:387` returns
  `Ok(vec![EMPTY_SYMBOL])` when every synthesized type is an error
  type. Earlier spec drafts (fixed in spec-2.2) specified `()`
  (unit atom). HE's behaviour is now authoritative; the spec was
  corrected. No HE change required.

- **(Q) `get-atoms` declared return type is `Atom`, not `Expression`.**
  `lib/src/metta/runner/stdlib/space.rs:131` declares
  `(-> SpaceType Atom)`. Earlier spec drafts (fixed in spec-2.2)
  said `Expression`. The actual return VALUE is always an
  Expression, but the declared signature uses the `Atom` meta-type
  to short-circuit interpreter-level type checks (§7.2). No HE
  change required.

- **(R) Math operations declare return type `Number`, not `Float`.**
  `lib/src/metta/runner/stdlib/math.rs` declares every math op with
  `Number` in both argument and return positions. Earlier spec
  drafts (fixed in spec-2.2) specified `Float` returns. HE's
  `Number` declaration is authoritative; the spec was corrected.

- **(S) `if-empty` is not implemented.**
  Earlier spec drafts (fixed in spec-2.2) listed `if-empty` in
  §11.7 and Appendix B. No HE implementation exists. The spec was
  corrected to remove the listing; users should use `(if-equal $x
  Empty ...)` instead.

- **(T) Variable ID counter does not detect saturation.**
  `hyperon-atom/src/lib.rs:222` uses an `AtomicUsize` counter with
  `fetch_add(1, Ordering::Relaxed)`. On 64-bit platforms this is a
  64-bit counter that wraps silently per Rust reference on saturation.
  The spec (§3.3.1, added in spec-2.3) requires either an abort or a
  widened scheme; HE does neither. Preferred HE fix: wrap the
  increment in a `checked_add` and raise a runner-abort error on
  overflow, OR add a `u128` secondary counter.
  *Implementation guidance for HE users:* In practice, 2^64 fresh
  variable allocations per program execution is unreachable; the
  severity is LOW. Conformant tests SHOULD NOT attempt to exhaust
  the counter (the test would itself exceed any realistic execution
  time). Tracked for implementation review rather than automated
  testing.

- **(U) Pragma scoping is runner-global flat table, not per-module
  with parent-fallback.** [spec-3.0; spec-3.0.4 reaffirmed]
  HE 0.2.10 stores pragmas in a runner-wide settings table at
  `lib/src/metta/runner/mod.rs` (`max-stack-depth` read at line 1100,
  `interpreter` at line 1123, `type-check` at line 483). The grounded op
  `PragmaOp` (`lib/src/metta/runner/stdlib/core.rs` lines 17-57) writes
  to this shared table. The spec (§9.8.2) requires per-module scoping
  with parent-fallback (rule E-PRAGMA-LOOKUP at runner level per
  spec-3.0.4 architecture). HE's behavior is observably distinct: a
  pragma set in module A is visible to a sibling module B when both
  share the same runner.

  Severity: MEDIUM (observable divergence, but workaround exists).
  Preferred HE fix: introduce a per-module `pragma_table` field in
  `MettaMod`, plus an `import_chain` field, and route reads through
  the spec §9.8.2 `pragma_lookup(k, current_module, runner_state)`
  recurrence. Replace the runner-wide settings table for the four
  recognised pragma keys.

  *Implementation guidance for HE users:* Programs that use pragmas
  across multiple modules are non-portable. Conformance tests
  `T07-integration/050-pragma-scope-isolated` and
  `T07-integration/052-pragma-shadow` are marked
  `expected_failures` against HE 0.2.10. Tests `051-pragma-inherit`
  and `053-pragma-after-import` happen to pass on HE because the
  runner-global behavior coincidentally matches the expected
  per-module semantics in those specific scenarios.

- **(V) `das-barrier!` is unimplemented in HE.** [spec-3.0.5]
  HE 0.2.10's DAS module (`lib/src/metta/runner/builtin_mods/das.rs`)
  registers no `das-barrier!` token; the `DasModLoader::load_tokens`
  function (lines 60-124) catalogues `new-das!`,
  `das-join-network!`, `das-services!`, `das-service-status!`,
  `das-set-param!`, `das-get-params!`, `das-create-context!`,
  `das-evolution!`, `das-link-creation!`, and `das-helpers!` only.
  Spec §17.4 and §21.13.5 specify `das-barrier!` normatively as the
  cross-replica synchronization primitive; without it,
  EVENTUAL-L-SPACE (§21.3.1.4) cannot be tightened to L-SPACE on a
  multi-replica deployment.

  Severity: HIGH for any program targeting MT-Shared/MT-Partitioned
  with multiple replicas; LOW for HE 0.2.10 itself because HE
  declares sub-profile ST and §E.9.3(L) exempts ST implementations
  from §21 obligations.

  *Preferred HE fix:* Add a `DasBarrierOp` grounded op modeled on
  `DasJoinNetworkOp` whose `execute` calls into a future
  `metta-bus-client::DistributedAtomSpace::barrier()` method. Gate
  on a new `das-mt` Cargo feature so existing builds stay binary-
  compatible.

  *Implementation guidance for HE users:* Programs requiring
  cross-replica synchronization MUST defer to a future `das-mt`-
  feature HE build or a non-HE conformant implementation.
  Conformance test `T08-concurrency/301-das-converged-bisimilarity`
  is marked `expected_failures` in `conformance/profile-full.yaml`
  against HE 0.2.10.

- **(W) HE delegates DAS distributed semantics to an external crate.**
  [spec-3.0.5; SCOPE NOTE]
  The vector-clock / replica state-machine / EVENTUAL-L-SPACE /
  DAS-CONVERGENCE machinery (§21.3.1) does not appear in HE source.
  HE imports it transitively via the `metta-bus-client` crate from
  `singnet/das` (`das.rs:13-15`). The §21.3.1 model is binding on any
  DAS implementation; HE-source inspection cannot verify it. Any
  conformance audit against HE for these clauses MUST therefore audit
  the transport library at its pinned commit, not HE alone.

  Severity: SCOPE NOTE (no HE behaviour change required).

  *Implementation guidance for HE users:* Treat `metta-bus-client`'s
  pinned commit as part of the HE conformance surface for §21.3.1.
  When upgrading the crate version, re-audit against the spec.

- **(X) `das-link-creation!` registers a malformed type atom.**
  [spec-3.0.5; severity raised at spec-3.0.6]
  `lib/src/metta/runner/builtin_mods/das.rs:530` returns
  `Atom::sym("LinkCreationDas")` from `LinkCreationDasOp::type_`,
  whereas the spec (post spec-3.0.6 correction) declares the op as
  `(-> Atom Atom* %Undefined%)` variadic (§17.4). The bare-symbol
  type breaks ALL type-driven dispatch (§07.9), not only
  `(get-type …)` introspection: rule TC-APPL-FN cannot pattern-match
  an arrow against the symbol `LinkCreationDas`, so any program
  using `das-link-creation!` in a type-checked position will fail
  typing. Applicative call still succeeds via the grounded-execute
  path.

  Severity: HIGH (formerly MEDIUM at spec-3.0.5; raised at
  spec-3.0.6 after audit confirmed type-checking — not just
  introspection — is broken).

  *Preferred HE fix:* Construct an `Atom::expr` for a variadic
  arrow approximation analogous to `DasHelpersOp::type_` at
  `das.rs:572`:
  `Atom::expr([ARROW_SYMBOL, ATOM_TYPE_ATOM, ATOM_TYPE_ATOM, ATOM_TYPE_UNDEFINED])`
  (the variadic remainder cannot be expressed in the current arrow
  form; this minimum captures the head + first template).

  *Implementation guidance for HE users:* Type-checking-enabled
  programs (e.g., under `(pragma! type-check auto)`) MAY observe
  failures unrelated to the underlying DAS state. Tests calling
  `(get-type das-link-creation!)` are marked `expected_failures`.

- **(Y) `das-set-param!` errors are unstructured 3-element strings.**
  [spec-3.0.5]
  `das.rs:357-361` emits `Err(ExecError::from(format!("DAS Param '{}'
  does not exist", key)))`, which the runner wraps as a 3-element
  Error `(Error (das-set-param! …) "<message>")`. The spec (§C.7k,
  introduced in spec-3.0.5) prefers the 4-element form
  `(Error (das-set-param! …) BadDasParam <key-symbol>)`. Both forms
  are conforming under §C.1.1, but the 4-element form supports
  introspection via `(unify $err (Error $call BadDasParam $k) … …)`;
  the 3-element form requires string-substring matching.

  Severity: LOW (semantic equivalence holds; only introspection
  ergonomics differ).

  *Preferred HE fix:* Refactor `SetDasParamOp::execute` to construct
  the 4-element form via `Vec<Atom>` rather than `ExecError::from`,
  and add the `(: BadDasParam ErrorDescription)` declaration to
  HE's stdlib roster (§E.9.2(K)).

  *Implementation guidance for HE users:* Existing programs that
  pattern-match the 3-element form continue to work; portable code
  SHOULD use the 4-element form via `if-error` generically.

- **(Z) `new-das!` accepts non-Symbol atoms via stringification.**
  [spec-3.0.5; wording broadened at spec-3.0.6]
  `das.rs:165-166` calls `host_id_from_atom` from `metta-bus-client`
  (`metta-bus-client/src/lib.rs:250`):
  `let host_id = atom.to_string().replace("(", "").replace(")", "");`
  — this accepts ANY atom whose `Display` form (after paren
  stripping) reduces to `host:port[-portRange]`, including bare
  Symbol atoms (spec-conformant), nested Expression atoms (e.g.,
  the HE integration test's `(localhost:52000-52099)` at
  `integration_tests/das/test.metta:3`), and even Symbol atoms
  whose contents happen to contain parens. The helper performs no
  structural inspection.

  Severity: LOW. The widening clause added to §17.4 in spec-3.0.5
  authorizes this superset behaviour as a permitted strict
  extension; no HE fix is needed. The spec-3.0.6 update broadens
  the wording to acknowledge the full range of accepted atoms,
  not only 1-element Expression atoms as originally claimed.

  *Implementation guidance for HE users:* No action; the spec's
  widening clause is the authority.

- **(AA) `das-service-status!` hardcodes a 5-second block.**
  [spec-3.0.5]
  `das.rs:297` calls `sleep(Duration::from_secs(5))` after the first
  ownership-empty observation, then re-checks. The 5-second value
  is a literal constant, not configurable. Spec §17.4 (introduced in
  spec-3.0.5) requires the maximum block duration to be bounded
  AND SHOULD be configurable via a `das-set-param!` parameter
  (e.g., `service-status-timeout-secs`). HE's bound is satisfied
  (5 seconds is bounded); the configurability SHOULD is unmet.

  Severity: LOW (5 s is a reasonable default; only operational
  flexibility is missing).

  *Preferred HE fix:* Read the timeout from a new
  `service-status-timeout-secs` parameter via `self.params.lock()`
  and the existing `Properties::try_get` path; default to 5 if
  unset.

  *Implementation guidance for HE users:* Tests against
  `das-service-status!` should run with a per-test timeout budget
  ≥ 6 seconds. The `das-no-network`-tagged tests
  `T07-integration/031-das-service-status-unregistered` use the
  `ServiceNotRegistered` branch, which returns immediately and
  doesn't trigger the 5 s wait.

- **(BB) `das-helpers!` returns Error on unknown sub-ops, not
  NotReducible.** [spec-3.0.5; spec correction, NOT an HE bug]
  HE `das.rs:603-608` returns
  `Err(ExecError::from(format!("Helper function {} not found",
  helper_name)))` when the first argument names an unrecognized
  sub-op. An earlier draft of §17.4 said "the rest produce
  `NotReducible`"; spec-3.0.5 corrects §17.4 to match HE
  (`Error (...) "Helper function <name> not found"`).

  Severity: LOW (spec correction, no HE-side action).

  *Preferred HE fix:* None — HE is the reference; the spec was
  wrong.

  *Implementation guidance for HE users:* Programs that previously
  branched on `NotReducible` from `das-helpers!` were already
  broken against HE; spec-3.0.5 makes the correct behaviour
  normative.

- **(CC) `das-set-param!` panics on unparseable value text.**
  [spec-3.0.6]
  `das.rs:363` calls
  `let value = PropertyValue::parse_str(&children[1].to_string()).unwrap();`
  Per CLAUDE.md project hygiene (and §C.7d), the value-parse
  failure SHOULD surface as `(Error (das-set-param! …)
  IncorrectArgument)` rather than a process panic. The `.unwrap()`
  also violates the user-policy preference for `.expect("…")`
  (which provides actionable panic messages).

  Severity: MEDIUM (any malformed value triggers a runner panic
  rather than a recoverable Error).

  *Preferred HE fix:* Replace `.unwrap()` with
  `.map_err(|e| ExecError::from(format!("BadDasParam value: {e}")))?`
  so the parse failure surfaces as a 3-element Error consistent with
  the rest of the DAS error surface (§E.9.2(N)/(Y)).

  *Implementation guidance for HE users:* Programs SHOULD pre-validate
  property values (numeric strings for `UnsignedInt` keys, etc.)
  before calling `das-set-param!` on HE 0.2.10 to avoid runner
  termination.

- **(DD) `new-das!` is not lazy: socket binding and thread spawning
  happen during `execute()`.** [spec-3.0.6]
  `metta-bus-client/src/lib.rs:226-247` (`init_service_bus`) and
  `metta-bus-client/src/service_bus_singleton.rs:60-78`
  (`internal_init`) synchronously bind sockets in the configured
  port range and spawn the join-network thread. This makes
  `new-das!` unsuitable for "no-network" tests: port conflicts,
  hung sockets from prior runs, and parallel-test interference can
  cause failures unrelated to the operation under test. spec-3.0.6
  §17.4 adds a normative *Eager-I/O note* clarifying that
  conformance tests touching `new-das!` SHOULD tolerate transient
  bind/connect failures.

  Severity: MEDIUM (test-flakiness; not a correctness bug).

  *Preferred HE fix:* Split `new-das!` into a lazy handle-allocation
  path (returning the SpaceType immediately, no I/O) plus an
  explicit `das-connect!` op that performs the eager bind/spawn.
  This would also make `das-join-network!` a more natural separation.

  *Implementation guidance for HE users:* The `das-no-network` tag
  on conformance tests `T07/027–029, 031a` indicates "no DAS-bus
  traffic required", NOT "no I/O performed." Tests that include
  `new-das!` should be tagged `das-network-light` instead and use
  isolated port budgets when run in parallel.

- **(EE) `das-link-creation!` execute returns the Atom expression
  `(das-link-creation! Done)`, not Unit.** [spec-3.0.6;
  informational]
  `metta-bus-client/src/lib.rs:223` returns the marker atom
  `(das-link-creation! Done)` on successful link-creation; the prior
  spec-3.0.5 §17.4 entry incorrectly claimed a `(->)` Unit return.
  spec-3.0.6 §17.4 corrects this. No HE fix needed; the spec was
  wrong.

  Severity: NONE (informational divergence; no observable bug).

Found bugs will be added to this list as they are discovered.

### E.9.3 Sub-profile ST declaration

- **(L) HE is sub-profile ST; §21 primitives are absent.** Spec-2.0
  introduces the §21 Concurrency model with three sub-profiles. HE
  `0.2.10` is sub-profile **ST**: its kernel uses `Rc<RefCell<>>`
  throughout (`hyperon-space/src/lib.rs`), so concurrent access is
  not supported by-design. The spec is satisfied trivially at sub-
  profile ST. HE does NOT register `spawn!`, `await!`,
  `await-barrier!`, or `compare-and-swap-state!`; these are only
  required at sub-profile MT. Preferred HE evolution: introduce a
  feature-gated `Arc<RwLock<>>`-backed `DynSpace` variant and
  register the §21.13 primitives behind it. T08-concurrency tests
  are skipped automatically for ST implementations per §20.4.

## E.10 Coordination with HE development [I]

When HE code diverges from this spec, either:

- The spec should be patched (bump PATCH/MINOR as appropriate) to
  match HE's new behaviour, if the new behaviour is intentional.
- Or HE should be patched to match the spec, if the divergence is a
  regression.

The default presumption is that HE is authoritative at the commit
pinned by the spec; newer HE versions may require a new spec version.
