# §10 — Top-Level Runner

The **runner** drives evaluation of a MeTTa program from a source
stream. It interleaves parsing, directive dispatch, evaluation
(through `metta()` / the kernel), and result accumulation. This section
specifies the runner's observable behaviour.

## 10.1 Runner state [N]

A runner maintains:

- Current module (initially the top module).
- Module tree (§09.3).
- Input stream (the source being parsed).
- Pending directives (if parsing is stream-driven).
- Accumulated results per directive.
- Pragma settings per module.

## 10.2 Directive dispatch [N]

The runner processes directives in order of appearance:

```
while more directives:
    d = next directive
    if d is eval-directive (! a):
        results = metta(a, %Undefined%, current_module.space, empty_bindings)
        filter Empty atoms from results
        append results to per-directive output
    else:  # d is add-atom directive a:
        current_module.space.add(a)
```

The runner processes directives **atomically**: a directive is fully
processed before the next directive begins. This ensures space
mutations from directive `n` are visible to directive `n+1`, and
evaluation non-determinism does not interleave across directives.

### 10.2.1 Result format [N]

Each eval-directive produces a list of result atoms. The overall
runner output is a list of per-directive result lists:

```
Output ::= [[Atom]]
```

For a file containing `k` eval-directives, the output is a list of `k`
lists.

## 10.3 Add-atom directive [N]

An atom `a` that is not prefixed with `!` is added to the current
module's space via `space.add(a)`. The atom's **shape** is not examined
at add time: any atom may be added.

The runner does NOT distinguish `(= pattern body)` vs `(: name type)`
at add-atom time; they are simply atoms. Their shape is only examined
by `eval` (for equations) or by `get_atom_types` (for type
declarations) at query time.

## 10.4 Eval directive `!` [N]

An atom `a` prefixed with `!` is evaluated:

```
(! a)  →  metta(a, %Undefined%, current_space, empty_bindings)
```

The results are the output of the directive. `Empty` atoms are filtered
from the output (§06.3.5); other atoms (including `NotReducible`,
`Error`, and `()`) are retained.

### 10.4.1 Recognition of `!` at the runner level [N]

The runner reads the parsed atom stream and treats a top-level
atom whose head is the `!` symbol as an eval directive. Specifically:

- If a top-level atom `A` is exactly the symbol `!`, it MAY be
  treated either as a malformed eval directive (the eval atom is
  missing) or as the symbol `!` added to the space; implementations
  SHOULD emit a warning. Programs MUST NOT use bare `!`.
- If the parser has already combined `! a` into an expression
  headed by `!` (as §02.3.1 describes), the runner dispatches it
  as an eval directive.
- Inside any nested expression, `!` atoms are ordinary symbols and
  are NOT treated as directives by the runner; they simply appear
  as sub-expressions of the enclosing atom. This applies at every
  depth: `(f !g)` never triggers evaluation of `g` as a directive.

The decision to treat `!` as a directive is thus a **runner**
policy, layered atop the parser's syntactic production. A parser
that preserves `!` symbols verbatim (as §02.3.1 requires) is
sufficient to support this runner behaviour.

## 10.5 `import!` directive behaviour [N]

When the runner encounters `(import! target name)` at the top level,
it is processed as an eval directive (with the atom `(import! target
name)` evaluated by the `import!` grounded operation, §09.6).

### 10.5.1 Side effects of `import!` [N]

- Module loaded and cached (if not already).
- Dependency added to the current module.
- Tokenizer entries merged (for `&self` target).
- Space binding registered (for symbol target).

After `import!` completes, **all subsequent source text** in the current
module sees the merged tokenizer and space.

## 10.6 `pragma!` directive behaviour [N]

When the runner encounters `(pragma! key value)` at the top level, the
runner updates its settings table (see §9.8 for the authoritative list
of pragma keys and their semantics). Pragmas take effect immediately on
subsequent directives (but not retroactively on earlier ones).

Because `pragma!` is implemented as a grounded operation and the `!`
directive triggers evaluation, a `(pragma! …)` statement must be
prefixed with `!` at the top level (i.e. `!(pragma! max-stack-depth
100)`, not `(pragma! max-stack-depth 100)`; the latter merely adds the
atom to the space without executing the pragma).

## 10.7 `bind!` directive behaviour [N]

`(bind! symbol value)` adds a tokenizer entry mapping `symbol` to
`value` in the current module. Subsequent parsing in the current module
will see `symbol` resolve to `value`.

## 10.8 Text ingestion model [N]

The runner reads source text character-by-character (via `CharReader`).
Parsing proceeds atom-by-atom:

1. Skip whitespace/comments.
2. Optionally detect a leading `!` (directive marker).
3. Parse one atom.
4. Dispatch the directive.

No look-ahead across directive boundaries is needed; the parser produces
one atom (plus optional `!` marker) at a time.

## 10.9 Error handling in the runner [N]

Three kinds of errors can arise:

- **Parse errors**: raised by the lexer/parser (§01, §02). The runner
  halts parsing at the error, emits a diagnostic, and **stops
  processing** further directives (the runner enters a `TERMINATE`
  state; see `lib/src/metta/runner/mod.rs:1058-1061`). No "continue"
  recovery mode is defined by this spec.
- **Evaluation errors**: `Error` atoms produced during evaluation of
  an eval directive. These are NOT fatal; they are added to the
  result list like any other atom.
- **Add-directive type-check errors** [N]: When `pragma! type-check
  auto` is set (§8.14.1), add-atom directives whose atom fails
  `validate_atom` (§8.10.2) produce an `(Error a "Type check failed")`
  atom AND cause the runner to enter `TERMINATE` state — the type-check
  error is fatal for the current run, unlike eval errors. See
  `lib/src/metta/runner/modules/mod.rs:287-296`. With the default
  pragma (`off`), add directives do not type-check and never
  terminate. Programs that need fatal type-checking must explicitly
  set the pragma.

There is no `interpreter-error` pragma in HE. Error propagation through
`chain`-based sequencing is controlled at the program level via
`return-on-error` and `if-error` (§11.7).

Under sub-profile MT, a runner-level error TERMINATES only the runner
that observes it; sibling runners continue (§21.9 ERR-ABORT).

## 10.10 Standard library auto-load [N]

For Core or Full profile, the runner MUST auto-load the standard
library module (`"stdlib"`) into the top module as an immediate
dependency at runner initialisation. This makes stdlib ops available
without explicit `import!`.

Kernel-profile runners MAY skip stdlib auto-load, in which case
`!(+ 1 2)` would produce `NotReducible` (no equation for `+`).

## 10.11 REPL mode [I]

REPL mode is a variant of the runner that:

- Reads one directive at a time from interactive input.
- Emits results immediately after each eval-directive.
- Maintains all module state between directives.

REPL mode is not semantically different from batch mode; it differs
only in I/O timing.

## 10.12 Multiple runners [N]

Multiple runners MAY coexist in a single host process. They are
otherwise independent: module trees, spaces, tokenizers, and pragma
tables are per-runner.

**Shared Environment.** Runners in HE, by default, share a
process-wide `Environment` object
(`lib/src/metta/runner/mod.rs` — `common_env_arc`): module catalogs,
the module-source cache, and Git caches are shared across runners of the
same process. Two runners may therefore resolve the same module name to
the same cached loader. This sharing does not leak space state, pragmas,
or imports across runners — only loader/catalog data is shared.

Implementations MAY replace the shared Environment with a per-runner one
without breaking conformance; programs that rely on cross-runner cache
hits are not portable.

Reference: `lib/src/metta/runner/mod.rs` — `Environment::common_env_arc`,
used as the default environment of every freshly-constructed `Metta`
runner.

**Concurrent runners.** Implementations conforming at sub-profile
MT-Shared MAY execute multiple runners on different threads concurrently;
each runner is one abstract concurrent execution unit (§21.6 E-RUNNER).
Runners sharing a `DynSpace` see the space through the per-space
linearization of §21.3. A single runner MUST NOT be stepped concurrently
by two threads (§21.6 E-SINGLE-STEP); shared module caches MUST provide
linearizable lookup and insertion (§21.10 MOD-SHARED-CACHE).

## 10.13 Determinism of runner output [N]

Given the same source program and the same auto-loaded modules, the
runner's output MUST be:

- The same per-directive list of result atoms (as a **multi-set**, not
  necessarily ordered).
- The same ordered side-effect stream (stdout, file-IO).
- The same final module-space state.

Ordering within a directive's result list is implementation-defined;
conformance tests MUST mark order-sensitive tests as such.

## 10.14 `!`-prefix at intermediate source positions [N]

The `!` prefix is meaningful **only** at a directive boundary. Inside
an expression, `!` is an ordinary character. Inside another `!`-prefixed
directive, a further `!` does not stack.

### 10.14.1 `EXEC_SYMBOL` and the runner state machine [N]

HE represents the `!` directive marker as a distinguished atom
`EXEC_SYMBOL` produced by the parser. The runner processes a stream of
atoms through a three-state machine:

```
┌───────┐  add-atom  ┌───────────┐  EXEC_SYMBOL  ┌───────────┐
│  ADD  │ ─────────► │  ADD      │ ────────────► │ INTERPRET │
│       │            │           │               │           │
└───────┘            └───────────┘               └───────────┘
   ▲                                                  │
   │                                                  │
   │    atom = result of (metta atom %Undefined% Σ)   │
   └──────────────────────────────────────────────────┘
```

- **ADD**: The runner reads atoms into the current module's space. On
  seeing `EXEC_SYMBOL`, the runner transitions to INTERPRET; the next
  atom is the argument to evaluate.
- **INTERPRET**: The runner evaluates the atom via
  `metta(atom, %Undefined%, current_space, empty_bindings)`. The
  evaluation's result list is appended to the output as a new row.
  Then mode transitions back to ADD.
- **TERMINATE**: On parse error, the runner sets TERMINATE and
  ignores any subsequent input. Evaluation errors do NOT trigger
  TERMINATE; they appear in the result row as `Error` atoms.

**Trailing bare `!` at EOF [N].** If the INTERPRET mode is entered
(by seeing `EXEC_SYMBOL`) and the parser returns no further atoms
(EOF or whitespace-only remainder), the runner terminates the current
run without error and without producing any output row: the bare `!`
is silently discarded, and no atom is added to the space. This
matches HE's behaviour at `lib/src/metta/runner/mod.rs` where the
INTERPRET branch requires a subsequent atom and falls through
cleanly on its absence.

Only INTERPRET transitions append to the per-directive output list.
Add-atom directives do not add rows to the output.

Reference: `lib/src/metta/runner/mod.rs` — `MettaRunnerMode` enum
and the dispatch loop at `process_input_mut_arr_atom` /
`InterpreterWrapper` (lines ~1042–1109).

### 10.14.2 Initialisation `init.metta` [N]

When a `Metta` runner is constructed, it inspects the
`Environment::initialization_metta_file_path` (set via environment
variable or configuration file). If set and the file exists, the
runner auto-loads it into the top module before processing any user
input. This provides a user-configurable initialisation hook
(e.g., to set REPL pragmas or import favourite modules).

Reference: `lib/src/metta/runner/mod.rs:224-231`.

Implementations MAY omit the init-file mechanism (it is primarily a
REPL/user-experience feature). Programs that rely on it are not
portable across implementations that lack it.

## 10.15 Source reference [I]

- `lib/src/metta/runner/mod.rs` — runner state and dispatch logic.
- `lib/src/metta/runner/stdlib/module.rs` — `import!`, `include`,
  `pragma!`, `bind!` operations.
- `lib/src/metta/runner/catalog.rs` — catalog.

## 10.16 Conformance tests [N]

`conformance/T07-integration/`:

- Mixed add-atom and eval directives, with space mutations visible
  across directives.
- Import stdlib, then use stdlib ops.
- Parse error halts further processing.
- Eval error is reported but does not halt.
- `pragma! max-stack-depth 10` triggers `StackOverflow` on
  a deeper recursion.
