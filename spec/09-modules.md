# §09 — Module System

## 9.1 Overview [N]

A **module** is a named unit of MeTTa code with its own space, its own
tokenizer configuration, and its own dependency set. Modules form a
tree rooted at an implicit **top module** that hosts user-entered code.

The module system supports:

- Loading a module by name.
- Importing a module's space into the current module.
- Importing a module by symbol (binding a symbol to the imported
  module's space).
- Inline inclusion of a MeTTa source file.
- Git-backed module loading.
- A catalog registry for modules.

## 9.2 Module identity [N]

A module has:

- **Module ID**: an opaque identifier uniquely naming the module during
  a single runner execution. IDs are assigned sequentially by the
  runner; their specific values are not observable.
- **Module name**: a string (§9.2.1), typically of the form
  `"stdlib"`, `"foo-bar"`, `"top:outer:inner"`. Names are
  implementation-defined but MUST be deterministic for a given module
  source.
- **Space** (`DynSpace`): the atomspace storing the module's atoms.
- **Tokenizer**: the module's token configuration (§01.6).
- **Dependencies**: a set of modules this module imports.
- **Resource directory**: an implementation-defined path for file
  resources associated with the module.

### 9.2.1 Module name grammar [N]

Legal module-name characters are ASCII alphanumerics plus `_` and `-`.
Whitespace, `.`, `/`, and `\` are NOT permitted in segment names.
Segments are separated by the **colon** `:`. Examples:

```
stdlib                     ; single segment
foo-bar                    ; single segment with hyphens
top:outer:inner            ; absolute path (3 segments)
self:helper                ; relative path, from current module
```

The two distinguished segment prefixes are:

- `top` — the root module (the runner's top module, §9.3).
- `self` — the current module context at the point of name resolution.

Absolute paths begin with `top:`. Relative paths begin with `self:`
or with any segment (interpreted as a child of `self`). Bare names
like `stdlib` are normalised to a child of the current module
(`<current>:stdlib`); loader resolution then walks the loader chain,
falling back to catalog lookup if the relative candidate does not
resolve to an existing loader.

### 9.2.1a Name-resolution examples [N]

The following table shows how common import forms resolve. The
"current module" column refers to the module whose source is
being parsed (the module that executes the `import!`). The
"Normalised name" column shows the single fully-qualified path
produced by `normalize_relative_module_name`
(`lib/src/metta/runner/modules/mod_names.rs:87-104`); the
"Loader resolution" column shows the loader chain.

| Current module | Import form                     | Normalised name      | Loader resolution                                             |
|----------------|---------------------------------|----------------------|---------------------------------------------------------------|
| `top`          | `(import! &self "stdlib")`      | `top:stdlib`         | Relative first (no `top:stdlib` module); falls back to catalog entry `stdlib`. |
| `top`          | `(import! &self "self:helper")` | `top:helper`         | Relative.                                                     |
| `top`          | `(import! &self "top:foo")`     | `top:foo`            | Absolute.                                                     |
| `top:foo`      | `(import! &self "bar")`         | `top:foo:bar`        | Relative first (candidate sibling `top:foo:bar`); falls back to catalog entry `bar` if no sibling loader. |
| `top:foo`      | `(import! &self "self:bar")`    | `top:foo:bar`        | Relative.                                                     |
| `top:foo`      | `(import! &self "top:baz")`     | `top:baz`            | Absolute.                                                     |
| `top:foo:bar`  | `(import! &self "self:helper")` | `top:foo:bar:helper` | Relative.                                                     |

**Rationale [I]**. Bare names are normalised **relative to the
current module path** — this matches HE's
`concat_relative_module_path(base_path, mod_name)` behaviour and
lets a module re-export a sibling simply by name. Catalog lookup
is performed as a fallback when the relative candidate is not
resolvable to a loader; a developer writing `(import! &self
"stdlib")` inside a deeply nested module will find the catalog
entry provided no sibling `stdlib` module exists in the current
subtree. Users who require an unambiguous catalog lookup can still
use an explicit absolute path (`top:stdlib` or whatever the
catalog convention is in their loader chain).

### 9.2.1b Module cycle detection [N]

Per §9.3, cycles in the module dependency graph are forbidden. If
a module A transitively imports B, and B attempts to import A, the
`import!` directive evaluates to:

```
(Error (import! <target> "<cyclic-name>")
       "Module dependency cycle detected: A → … → B → A")
```

The error is a 3-element `Error` atom with a string message. The
exact message text is implementation-defined; programs that check
for cycles SHOULD pattern-match on the `Error` wrapper rather than
the message string.

**Source reference [I].** HE's
`lib/src/metta/runner/modules/mod.rs` module-load routine checks
for cycles via the dependency graph.

Reference: `lib/src/metta/runner/modules/mod_names.rs` — module name
validation (`module_name_is_legal`, `module_name_make_legal`), the
separator constant `MOD_NAME_SEPARATOR`, and
`normalize_relative_module_name`.

### 9.2.2 Module IDs [N]

The `ModId` type in HE is an opaque integer. Two values are reserved:

- `ModId::TOP = 0` — the runner's root (top) module.
- `ModId::INVALID = usize::MAX` — the sentinel for "no module".

Internal IDs during module loading may use the high bit as a
"relative" flag (HE internal encoding); this detail is
implementation-defined. Programs MUST NOT rely on any specific numeric
value of a ModId.

## 9.3 Module tree [N]

At runtime, the runner maintains a tree of loaded modules:

- The root is the **top module** (often anonymous, representing user
  input).
- Every other module has a parent (the module that first loaded it).
- Cycles are forbidden; if a module A transitively imports B and B
  attempts to import A, the import is rejected with an error.

## 9.4 `MettaMod` — abstract module record [N]

```
MettaMod ::= ⟨
  id : ModuleID,
  name : String,
  space : DynSpace,
  tokenizer : Tokenizer,
  dependencies : Set ModuleID,
  resource_dir : Option Path,
  loader : Box<dyn ModuleLoader>
⟩
```

### 9.4.1 `ModuleLoader` trait [N]

A module is produced by a `ModuleLoader`. The trait has two
supertrait bounds — `Debug` for diagnostics and `Send + Sync` so
that a loader is safely shareable across runners (§10.12, §21.6):

```
trait ModuleLoader: Debug + Send + Sync {
    fn load(&self, context: &mut RunContext) -> Result<(), String>;

    fn get_resource(&self, _key: ResourceKey)
        -> Result<Resource, String>
    { Err("module resource not available".into()) }

    #[cfg(feature = "pkg_mgmt")]
    fn prepare(&self,
               _local_dir: Option<&Path>,
               _update_mode: UpdateMode)
        -> Result<Option<Box<dyn ModuleLoader>>, String>
    { Ok(None) }

    fn pkg_info(&self) -> Option<&PkgInfo>            { None }
    fn load_tokens(&self, target: &MettaMod,
                   metta: Metta) -> Result<(), String>;
}
```

- `load` — the **required** entry point. Runs in the context of the
  loading module (`context.module()`), typically calls
  `context.init_self_module(space, resource_dir)` and pushes a parser
  onto the run context so that subsequent runner cycles parse the
  module's MeTTa source.
- `get_resource` — accessor for non-MeTTa resources (source, version,
  authors, description, or implementation-defined keys). Returns a
  `Result<Resource, String>` where `Resource` is the enum defined in
  §9.4.2. The default implementation returns an `Err`; most loaders
  override at least `MainMettaSrc`.
- `prepare` — optional, **gated by the `pkg_mgmt` crate feature** in
  HE. If present, the runner may run it before `load` to perform any
  asynchronous fetching (e.g., Git clone or catalog download); it
  takes the local resource directory and an update mode and returns
  an optional replacement loader (so a stub catalog loader can
  materialise itself into a concrete file-system or Git loader during
  preparation). The default is a no-op returning `Ok(None)`.
- `pkg_info` — returns optional **borrowed** package metadata
  (§9.11). Returning `&PkgInfo` (rather than an owned value) avoids
  cloning for every catalog consult.
- `load_tokens` — called to register grounded operations into the
  module's tokenizer.

### 9.4.2 `Resource` and `ResourceKey` [N]

```
ResourceKey<'a> ::= MainMettaSrc
                  | Version
                  | Authors
                  | Description
                  | Custom(&'a str)

Resource ::= File(BufReader<File>)
          |  Bytes(Cursor<Vec<u8>>)
```

- `MainMettaSrc` — the module's `.metta` source text.
- `Version` — UTF-8 encoded version string.
- `Authors` — UTF-8 encoded author list.
- `Description` — UTF-8 encoded description.
- `Custom(k)` — implementation-defined extension point. The key is a
  **borrowed** string slice (`&'a str`); the loader does NOT own it.

The `Resource` enum abstracts between streaming reads (e.g., an
on-disk file that may be large) and in-memory bytes (e.g., a
compiled-in stdlib blob). Consumers MUST NOT assume the underlying
representation; they access the resource through `std::io::Read` /
`std::io::BufRead`-shaped APIs.

Built-in loaders (`random`, `json`, `fileio`, etc.) implement
`get_resource(MainMettaSrc)` to return a `Resource::Bytes` over
their bundled `.metta` glue code. File-system loaders return
`Resource::File`; Git loaders return `Resource::Bytes` after cloning
into the local directory.

Reference: `lib/src/metta/runner/modules/mod.rs` — `ModuleLoader`
trait, `Resource` / `ResourceKey` enum definitions (lines ~573-655).

## 9.5 ModuleSpace — dependency-aware querying [I, implementation aid]

Because a module's space should transparently see its dependencies'
atoms for query purposes (e.g., to inherit stdlib equations), HE wraps
the raw space in a `ModuleSpace`:

```
ModuleSpace.query(q) = self.raw_space.query(q) ⊎ ⋃ dep. dep.space.query(q)
```

The ⊎ here is multiset union. This is an implementation convenience
that ensures queries against a module find atoms from dependencies.

Conformance requirement [N]: `(match &self pattern template)` against
the current module MUST find matches from imported dependencies.
Implementations MAY use any mechanism (wrapping spaces, atom copying,
cross-space iteration) to achieve this.

### 9.5.1 `module-space-no-deps` [N]

A grounded operation that returns the **raw** (dependency-stripped)
space of a loaded module — the space that contains only atoms added
directly in that module, not its dependencies' atoms.

**Signature.** `(-> Atom SpaceType)`
**Arity.** 1
**Semantics.** Given a module-name symbol, returns the module's
underlying `DynSpace` without the ModuleSpace wrapper. Queries
against the returned space see only the named module's own atoms.

**Use case.** Introspection and serialization: e.g., to print the
MeTTa source of a module without its transitive stdlib content.

**Errors.** If the module is not loaded:
`(Error (module-space-no-deps name) "Module name '…' not found")`.

**Source reference.** `lib/src/metta/runner/stdlib/module.rs` lines
199–208 (`ModuleSpaceNoDepsOp`).

## 9.6 `import!` — loading a module [N]

**Syntactic form:** `(import! <target> <name>)`.

Two sub-shapes:

- `(import! &self "name")` — load module `"name"` and import all its
  atoms into the current module's space (and merge its tokenizer into
  the current tokenizer).
- `(import! <symbol> "name")` — load module `"name"` and bind the
  symbol to the module's space (so `(match <symbol> q t)` queries that
  space).

### 9.6.1 Semantics [N]

```
(import! &self "name")  =>
  1. If "name" is already loaded: let M = that module; skip to step 4.
  2. Locate "name" via the module locator (§9.10).
  3. Load "name" as a new MettaMod M with parent = current module.
  4. Add M to the current module's dependencies.
  5. Merge M.tokenizer into the current module's tokenizer (registered
     *after* current, so M's entries are consulted first at lookup).

(import! sym "name")  =>
  Same as above, but instead of merging tokenizers, bind sym to a
  reference to M.space.
```

### 9.6.1a Target symbol normalisation [N]

If the target symbol `sym` in `(import! sym "name")` does not begin with
`&`, conforming implementations MUST prepend `&` to the symbol before
creating the tokenizer binding. For example, `(import! math "numerics")`
registers a token named `&math`, identical in effect to
`(import! &math "numerics")`.

Reference: HE's `MettaMod::import_dependency_as`
(`lib/src/metta/runner/modules/mod.rs:107–129`, condition at line 117
`if name.starts_with('&')`). Implementations that deviate from this
normalisation are non-conforming; programs depending on the raw (un-
prefixed) form are not portable.

### 9.6.2 Errors [N]

| Condition                                           | Error                                  |
|-----------------------------------------------------|----------------------------------------|
| Module `"name"` not found                           | Runtime error with descriptive message |
| Module load fails (parse error, missing file, etc.) | The propagating error                  |
| Cycle: attempting to import an ancestor             | Cycle error                            |

### 9.6.3 Reloading [N]

A repeated `(import! &self "name")` with the same `"name"` does NOT
reload; it reuses the existing module. Tokenizers are not re-merged on
subsequent imports.

## 9.7 `include` — inline inclusion [N]

**Syntactic form:** `(include <module-name>)` where `<module-name>` is
a symbol atom naming a loadable module (not a filesystem path — HE's
`include` dispatches through the module loader).

Semantics: load the named module's `MainMettaSrc` resource (via
`ResourceKey::MainMettaSrc`, §9.4.2) and parse-and-interpret its
contents *in the context of the current module*. No new module is
created; all effects (atoms added, pragmas set, imports performed)
happen in the current module. The loaded module's tokenizer is NOT
merged.

### 9.7.1 Return value [N]

`include` returns the results of the **last** directive in the
included source only. Intermediate results from earlier directives
in the included source are discarded. This is a documented wart of
HE's implementation (`lib/src/metta/runner/stdlib/mod_ptr.rs:146–
150`); the asymmetry arises because `include` uses the same runner
state machine as top-level parsing (§10.14.1) and only the last
INTERPRET row survives the call.

Programs should prefer `import!` when the full result-stream matters
and use `include` when only side effects (atom registration, pragma
setting) are significant.

## 9.8 `pragma!` — configuration [N]

**Syntactic form:** `(pragma! <key-symbol> <value>)` where `<key-symbol>`
is a symbol atom (not a string).

Sets a pragma in the runner-wide settings table. Pragmas affect runtime
behaviour of subsequent directives.

### 9.8.1 Recognised pragmas [N]

| Key               | Value shape                          | Default      | Effect                                                                                                                                                                                                                  |
|-------------------|--------------------------------------|--------------|-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `max-stack-depth` | Number (non-negative)                | 0 (disabled) | Maximum kernel stack depth at `(metta …)` boundaries (§6.3.3). Negative argument ⇒ `UnsignedIntegerIsExpected` error.                                                                                                    |
| `interpreter`     | Symbol                               | (unset)      | If set to `bare-minimal`, the runner dispatches eval directives directly to the kernel `(eval …)` instruction, bypassing type-driven top-level dispatch (§07).                                                          |
| `type-check`      | Symbol                               | (unset)      | If set to `auto`, ill-typed expressions produce `Error` atoms at evaluation time rather than evaluating as data (§08.14).                                                                                               |
| `sub-profile`     | Symbol (read-only from MeTTa)        | (from manifest) | Exposes the declared §21.2 sub-profile (`ST`, `MT-Shared`, `MT-Partitioned`, `MT-Snapshot`) as the value of `(pragma! sub-profile)`. Setting `(pragma! sub-profile <value>)` is a no-op when `<value>` matches the manifest; otherwise it raises `SubProfileManifestConflict` (§C.7h). |

No other keys are recognised. Setting an unknown key is a silent no-op
(HE stores any key; only the listed keys have observable effect).

**Implementation gap [I, §E.9.2].** HE 0.2.10's `PragmaOp`
(`lib/src/metta/runner/stdlib/core.rs:17-57`) validates only the
`max-stack-depth` key (raising `UnsignedIntegerIsExpected` on
negative values). Validation of `sub-profile`, `interpreter`, and
`type-check` is **not** implemented: setting
`(pragma! sub-profile MT-Shared)` when the manifest declares `ST`
currently succeeds silently in HE, contrary to the normative
`SubProfileManifestConflict` clause above. Conforming implementations
MUST enforce the mismatch check; HE's gap is tracked at §E.9.2(M) and
a conformance test covering this case (`T08-concurrency/112-
sub-profile-pragma-conflict`) is already in the suite.

### 9.8.2 Scope [N, spec-3.0.4]

Pragmas are scoped **per-module with parent-fallback**, stored in
runner-level state (§10.X). The runner maintains a per-loaded-module
record containing each module's pragma table and import chain.

- Each loaded module `m` has a `pragma_table[m]` accessible from the
  runner's module-state record.
- A `(pragma! k v)` directive sets `pragma_table[current_module][k] := v`
  for the **current** module only.
- A `(pragma! k)` read-form lookup walks the current module's import
  chain (recorded in the runner's module state) from current module
  upward, returning the first defined value or the documented default
  (§9.8.1).

Formally, pragma lookup is the runner-level rule **E-PRAGMA-LOOKUP**
(§07.X):

```
pragma_lookup(k, current_module, runner_state) =
  match runner_state.pragma_tables[current_module].get(k):
    Some(v) => v
    None    => match runner_state.import_chains[current_module]:
      []         => default_value(k)              (per §9.8.1 table)
      [m_p; ..]  => pragma_lookup(k, m_p, runner_state)  (recurse)
```

**Sub-module semantics [N].** A submodule loaded via `import!`
inherits its parent's pragma values transparently. Setting a pragma in
the submodule shadows the parent's value within the submodule's scope
only — sibling submodules and the parent itself are unaffected.

**Cross-module isolation [N].** A pragma set in module `A` is **NOT**
visible to module `B` unless `B` imports `A` (and only in the
inherit-direction). Two siblings of a common parent see only their
inherited values, not each other's.

**Default values [N].** When a pragma key has no value anywhere in the
import chain, the default from §9.8.1's recognised-pragmas table
applies.

**Architecture note (spec-3.0.4).** Earlier spec drafts placed the
per-module pragma table inside the kernel-level module context `μ`.
spec-3.0.4 moves it to runner-level state to align with HE's
architecture (§6.1.3 revision). Pragma rules are thus §07
top-level rules, not §06 kernel rules. The semantics are identical;
only the placement in the formal model changed.

**HE compatibility [I, §E.9.2(U)].** HE 0.2.10 stores pragmas in a
runner-global settings table at `lib/src/metta/runner/mod.rs`
(`max-stack-depth` read at line 1100, `interpreter` at line 1123,
`type-check` at line 483) — flat global instead of per-module +
parent-fallback. The grounded op `PragmaOp`
(`lib/src/metta/runner/stdlib/core.rs` lines 17-57) writes to this
shared table. To conform to spec-3.0.4, HE would need to introduce a
per-module pragma table in `MettaMod` and route reads/writes through
it. Until that fix lands, HE programs using pragmas across multiple
modules are non-portable to spec-conformant implementations.

**Conformance disposition [N].** Conformance tests
`T07-integration/050-053` exercise per-module pragma scoping:
- `050-pragma-scope-isolated` — module A sets pragma, module B reads
  default. (HE: expected_failure.)
- `051-pragma-inherit` — submodule reads parent's set value.
- `052-pragma-shadow` — submodule overrides parent's value; sibling
  submodule unaffected. (HE: expected_failure.)
- `053-pragma-after-import` — import does not leak pragmas into
  importer.

Implementations declaring spec-3.0 conformance MUST pass `050-053`.

## 9.9 `bind!` — variable-to-atom binding at module level [N]

**Syntactic form:** `(bind! <symbol> <atom>)`.

Creates a **tokenizer entry** that maps a future occurrence of
`<symbol>` to the grounded atom wrapping `<atom>` at parse time.
Subsequent source in the module that mentions `<symbol>` will see the
bound atom.

### 9.9.1 Semantics [N]

```
(bind! sym value)  =>
  register tokenizer entry: regex = <name of sym, verbatim>,
  constructor = (λ _. value_atom)
```

The registration is scoped to the current module.

**Note on regex anchoring [N].** HE's `bind!` calls
`Regex::new(token)` with the bound symbol's name used verbatim as the
regex — **without** wrapping in `^…$` anchors. The tokenizer's
`find_token` (§1.6.1) calls `is_match` against the entire candidate
word token's text, so in practice only word tokens whose text matches
the regex end-to-end resolve to the bound value. Name metacharacters
with regex significance (e.g., `+`, `*`, `.`, `|`) retain their regex
behaviour: `(bind! &foo+ x)` registers a regex matching `&foo`,
`&foo+`, `&foooo+`, etc. Implementations MAY anchor with `^…$`
without loss of conformance; programs binding names containing regex
metacharacters SHOULD escape them or avoid such names.

### 9.9.2 Edge case: `bind!` of a space

A common idiom:

```
(bind! &myspace (new-space))
```

This captures the value of `(new-space)` (a fresh space) at the point
of the `bind!`. Subsequent `&myspace` resolves to the same space
throughout the module.

## 9.10 Module locator [I]

How a module name `"foo-bar"` maps to a concrete source (filesystem,
git repository, catalog entry, builtin) is implementation-defined. HE
uses:

1. **Builtin catalog**: modules like `"corelib"`, `"stdlib"`,
   `"random"`, `"json"`, `"fileio"`, `"das"`, `"catalog"`, and
   `"skel"` are built into the runner and registered during
   `Metta::new*` (`lib/src/metta/runner/modules/builtin_mods/mod.rs`).
2. **Git catalog**: registered Git repositories (§9.12).
3. **Filesystem**: a configured module search path.
4. **In-memory overrides**: via `register-module!` (§9.11).

Conformance: an implementation MUST be able to resolve the name
`"stdlib"` for Core profile and each of the builtin-module names for
Full profile.

### 9.10.1 `corelib` vs `stdlib` [N]

MeTTa's standard library is logically split into two layers:

- `corelib`: Rust built-ins (kernel-exposed ops, arithmetic,
  atom ops, I/O primitives) registered directly from Rust.
- `stdlib`: MeTTa-defined helper module that depends on `corelib`
  and bundles `stdlib.metta` (documentation DSL, `switch`, `case`,
  `assert*`, `let*`, etc.).

**Duality precondition [N].** The observable `corelib`/`stdlib` split
exists only when the host runtime supplies an **explicit stdlib
loader** (via `Metta::new_with_stdlib_loader`). In pure-Rust HE
runtimes constructed via `Metta::new()`, **`stdlib` is registered as
an alias of `corelib`** (`lib/src/metta/runner/mod.rs:170-200`):
both names resolve to the same loaded module, and no separate
`stdlib.metta` helper layer is loaded. The Python binding's
`_priv_load_module_stdlib` (`python/hyperon/runner.py:132`) is the
canonical driver that supplies a distinct `stdlib` loader.

When a new module is loaded, both `corelib` and `stdlib` are
**auto-imported** by default (even in the alias case, which results
in `corelib`'s ops being accessible under either name). The
auto-import may be suppressed by passing `no_stdlib = true` to
`Metta::new_with_config` (for the top module). Modules that want the
corelib without the MeTTa helper layer (when the layer exists) can
depend on `corelib` only. This split is observable in runtimes with a
separate stdlib loader: a module built with `no_stdlib` still has
arithmetic via `corelib`.

Reference: `lib/src/metta/runner/modules/mod.rs:85-94` — auto-import
logic for `corelib_mod_id` and `stdlib_mod_id`.
Reference: `lib/src/metta/runner/mod.rs:170-200` —
`Metta::new_with_stdlib_loader` that either aliases or installs a
distinct stdlib.

### 9.10.2 Catalog search paths [I]

HE searches several standard locations in order:

1. Paths registered via `RRegisterCatalog` at runtime.
2. `register-module!`-registered paths.
3. The `working_dir`'s `./modules/` subdirectory.
4. The per-user config directory:
   - Linux: `$XDG_CONFIG_HOME/metta/` or `~/.config/metta/`
   - macOS: `~/Library/Application Support/io.TrueAGI.metta/`
   - Windows: `%AppData%\TrueAGI\metta\config\`
5. The compiled-in built-in catalog.

Reference: `lib/src/metta/runner/pkg_mgmt/catalog.rs` —
`ModuleCatalog` trait, `DirCatalog`, `LocalCatalog`, `GitCatalog`,
`ManagedCatalog`.

### 9.10.3 Module file formats [N]

Two filesystem formats are recognised:

- **Single-file module**: a bare `.metta` file. The module name is
  the file-name stem. Entry point is the whole file.
- **Directory module**: a directory containing a `module.metta`
  entry-point. Optional `pkg-info.json` in the directory declares
  metadata (§9.11). The directory name is the module name.

Implementations MAY support additional formats (e.g., `pkg-info.metta`
declared in-source). Format support is implementation-defined.

## 9.11 Package metadata (`PkgInfo`) [N]

A module may declare package metadata through `ModuleLoader::pkg_info`.

```
PkgInfo ::= ⟨
  name      : Option String,
  version   : Option SemVer,        ; MAJOR.MINOR.PATCH
  strict    : Bool,                 ; require exact-version deps
  deps      : Map<String, DepEntry>
⟩

DepEntry ::= ⟨
  fs_path       : Option Path,         ; local-path override
  git_location  : Option GitLocation,  ; remote URL + ref
  version_req   : Option VersionReq    ; semver match
⟩
```

- `name` — canonical module name for catalog lookup.
- `version` — SemVer 2.0 version string; for catalog resolution.
- `strict` — if `true`, dependency version matches must be exact
  (the default allows compatible-range matches).
- `deps` — named dependencies. Each `DepEntry` specifies a `fs_path`
  (local filesystem override), a `git_location` (remote Git ref), or
  a `version_req` (catalog lookup with version matcher). At least
  one must be set.

### 9.11.1 Dependency resolution [N]

When `import!` encounters a module name, the runner resolves it as
follows (`lib/src/metta/runner/pkg_mgmt/catalog.rs`):

1. If the module is already loaded in the current runner: reuse.
2. If the current module's `PkgInfo.deps` contains an entry for that
   name: use that entry's `fs_path`, `git_location`, or
   `version_req`.
3. Otherwise, search the catalog chain (§9.10.2) and pick the newest
   version satisfying any applicable `version_req` via
   `lookup_newest_with_version_req`.
4. If no match: produce an error.

### 9.11.2 `register-module!` and catalog registration [N]

See §9.11 (next section) for the `register-module!` grounded op and
§9.12 for `git-module!`; these bypass the catalog search and register
a module directly. `pkg_info` may still be read from the registered
module for dependency discovery of its transitive deps.

### 9.11.3 Availability [N]

Package metadata features require Cargo feature `pkg_mgmt`. Kernel-
profile implementations without package management MUST still accept
a bare `pkg-info`-less module and load it as if `PkgInfo = default`.

## 9.12 `register-module!` — runtime module registration [N]

**Syntactic form:** `(register-module! <path>)`.

**Arity.** 1. The argument is a string-like atom (`String`-grounded or
symbol) naming a filesystem path to a module source (single `.metta`
file or module directory).

**Semantics.** Calls `Metta::load_module_at_path` on the host path. The
module name is derived from the path by the platform's module-format
handlers (single-file-name stem for `.metta` files; directory name for
directories). On success returns `()`; on failure returns an error atom
via `ExecError::from(error_message)`.

**Errors.** If the argument is not string-like:
`"register-module! expects a file system path; use quotes if needed"`.

**Availability.** Requires feature `pkg_mgmt`; absent in Kernel-profile
implementations that omit package management.

Reference: `lib/src/metta/runner/stdlib/package.rs`, `RegisterModuleOp`
(lines 11–51). Signature at line 27.

## 9.13 `git-module!` [N]

**Syntactic form:** `(git-module! <url>)`.

**Arity.** 1. The argument is a string-like atom (`String`-grounded or
symbol) containing a Git repository URL.

**Semantics.** Fetches the module at `<url>` from Git (or from a local
Git cache if the repo was fetched earlier), extracts a module name via
`mod_name_from_url`, and registers the module in the runner's catalog
without importing it. After `git-module!`, `(import! &self <mod-name>)`
will succeed.

**Errors.** If the URL cannot be parsed for a module name:
`"git-module! error extracting module name from URL"`. If no local cache
directory is available and git support is not compiled in:
`"Unable to pull module \"<name>\" from git; no local \"caches\"
directory available"`.

**Availability.** Even without the `git` feature, `git-module!` can
succeed if the referenced repo is already present in the local cache;
the `git` feature enables fresh clones/pulls. Not required for Kernel or
Core profile.

**Future extension [I].** A 4-argument form
`(git-module! <url> <branch> <tag> <local-name>)` is **reserved** for
future revisions. HE 0.2.10 accepts only the 1-argument form; a
future revision may add the 4-argument form without breaking
backward compatibility. Programs targeting the current spec MUST
NOT assume a 4-argument form is accepted. See §E.9.1 item (F) for
the historical note.

Reference: `lib/src/metta/runner/stdlib/package.rs`, `GitModuleOp`
(lines 53–111). Signature at line 76.

## 9.14 `mod-space!` — access a module's space [N]

**Syntactic form:** `(mod-space! <module-name>)`.

Returns the space of the named loaded module, as a DynSpace grounded
atom. Errors if the module is not loaded.

## 9.15 `print-mods!` — debugging aid [N]

**Syntactic form:** `(print-mods!)`.

Prints all loaded modules (names, IDs, and dependency edges) to stdout.
Side-effect only; returns unit.

## 9.16 Module-level separation [N]

Two loaded modules `M₁`, `M₂` are **independent** if neither imports
the other and neither is an ancestor of the other. In this case:

- Atoms in `M₁`'s space are not visible in `M₂`.
- Tokenizer entries in `M₁` are not active in `M₂`.
- Pragmas set in `M₁` do not affect `M₂`.

## 9.17 Examples [I]

```
; load stdlib (usually automatic); then load random
(import! &self random)

!(random-int &rng 1 10)    ; returns a random int

; load under a symbol
(import! &math "numerics")
!(match &math (: sqrt $T) $T)
```

## 9.18 Source reference [I]

- `lib/src/metta/runner/modules/` — module-system implementation.
- `lib/src/space/module.rs` — ModuleSpace.
- `lib/src/metta/runner/stdlib/module.rs` — module stdlib ops.
- `lib/src/metta/runner/catalog.rs` — catalog management.

## 9.19 Conformance tests [N]

Module-system tests are in `conformance/T07-integration/`:

- Import stdlib and use a stdlib op.
- Import with `&self` vs. symbol target.
- `include` of a relative-path file.
- Cycle detection.
- `mod-space!` retrieval.
- `bind!` persistent through re-parsing.
