# §17 — Builtin Modules

Built-in modules are optional modules that implementations MAY provide.
They are required for Full profile; optional for Kernel and Core
profiles. Unlike stdlib, builtin modules must be imported explicitly
via `(import! &self <module-name>)`.

Implementations that do not ship a given builtin module MUST produce a
well-formed error on import rather than silently no-op.

## 17.1 `random` — random number generation

**Module name.** `random`
**Imported tokens.** `&rng` (global RNG instance), plus grounded function
atoms.

### `random-int`

**Signature.** Grounded: `(-> RandomGenerator Number Number Number)`
**Arity.** 3. Params: RNG instance, start (inclusive), end (exclusive).
**Semantics.** Returns a random integer in `[start, end)`.
**Errors.** `(Error (random-int rng s e) RangeIsEmpty)` if `s ≥ e`.
**Side effects.** Mutates RNG state.
**Example [N].**
```
!(random-int &rng 1 10)  ; ⇒ some integer in 1..9
```

### `random-float`

**Signature.** Grounded: `(-> RandomGenerator Number Number Number)`
**Arity.** 3
**Semantics.** Returns a random float in `[start, end)`.

### `set-random-seed`

**Signature.** Grounded: `(-> RandomGenerator Number (->))`
**Arity.** 2
**Semantics.** Seeds the RNG with the given integer seed.
**Determinism.** After seeding with seed `s`, subsequent random calls
MUST produce the same sequence on every implementation that uses the
same underlying RNG algorithm. Because different implementations may
use different RNG algorithms (HE uses Rust's `rand::StdRng`),
cross-implementation bisimilarity of seeded RNG output is **not
required** but is achievable if both use the same algorithm.

### `new-random-generator`

**Signature.** Grounded: `(-> Number RandomGenerator)`
**Semantics.** Creates a new RNG with the given seed.

### `reset-random-generator`

**Signature.** Grounded: `(-> RandomGenerator (->))`
**Semantics.** Resets the RNG to OS randomness.

**Implementation note [I].** HE registers this signature using the
`UNIT_ATOM` constant (`()`) in the return position rather than
`UNIT_TYPE` (`(->)`) — a minor inconsistency with `set-random-seed`
(which uses `UNIT_TYPE`). Observable behaviour is unaffected because
`(->)` and `()` are distinguishable only as types; `reset-random-generator`
is reached via an applicative call path that does not consult the
return type. Conforming implementations SHOULD use `UNIT_TYPE` for
return-position unit. See Appendix E.9 (Known discrepancies).

### `flip`

**Signature.** Grounded: `(-> Bool)`
**Semantics.** Returns `True` or `False` with 50/50 probability, using
the global RNG (`&rng`).

### `&rng`

**Token.** Nullary grounded atom wrapping the global RNG.

**Source reference.** `lib/src/metta/runner/builtin_mods/random.rs`.

## 17.2 `fileio` — file input/output

**Module name.** `fileio`
**Imported tokens.** Grounded function atoms (no special tokens).

### `file-open!`

**Signature.** `(-> String String FileHandle)`
**Arity.** 2. Params: path, mode string.
**Semantics.** Opens a file with the given path. The mode string is
scanned **character-by-character**; each recognised character sets an
**independent** boolean on the underlying `OpenOptions`:

| Char | Effect                                  |
|------|-----------------------------------------|
| `r`  | Open for reading (`.read(true)`).       |
| `w`  | Open for writing (`.write(true)`).      |
| `c`  | Create if not exists (`.create(true)`). |
| `a`  | Open in append mode (`.append(true)`).  |
| `t`  | Truncate on open (`.truncate(true)`).   |

Multiple characters may be combined (e.g., `"wc"` = write + create,
`"rw"` = read + write). Order is not significant.

**Mode combination constraint [N].** The `c` (create) flag requires
`w` (write) to be effective: the underlying OS call will reject
`.create(true)` without `.write(true)` or `.append(true)`. A bare
`"c"` mode returns an OS-level error at open time.

Unrecognised characters in the mode string are silently ignored.
Returns a `FileHandle` grounded atom on success.
**Errors.** `(Error (file-open! …) "Failed to open file with provided
path=… and options=…")` on any OS-level failure. Note that specific OS
reason text is **not** propagated; the error message is uniform.
**Side effects.** Opens an OS file descriptor (cleaned up when the
`FileHandle` atom is dropped).

### `file-read-to-string!`

**Signature.** `(-> FileHandle String)`
**Semantics.** Reads the full file contents as a string.

### `file-write!`

**Signature.** `(-> FileHandle String (->))`
**Semantics.** Writes the string's byte representation to the file at
its current seek position. Returns `()`.
**HE behaviour note [I].** In HE `0.2.10`, a failure of the underlying
OS write **panics** the runner (`.expect("Failed to write file")` at
`lib/src/metta/runner/builtin_mods/fileio.rs:182`) rather than producing
an `Error` atom. Conforming implementations SHOULD surface OS errors as
`(Error (file-write! …) <msg>)` rather than panicking. See Appendix E.9.

### `file-seek!`

**Signature.** `(-> FileHandle Number (->))`
**Semantics.** Seeks the given byte offset (`SeekFrom::Start`). Returns
`()`.
**HE behaviour note [I].** HE **silently swallows** seek errors (the
Rust source discards the `Result` of `seek()` via `let _ = …` at
`fileio.rs:191`). Conforming implementations MAY report OS-level seek
errors as `Error` atoms; programs depending on the swallowing behaviour
are not portable.

### `file-read-exact!`

**Signature.** `(-> FileHandle Number String)`
**Semantics.** Reads exactly `n` bytes and returns them as a `String`
grounded atom. If the bytes are not valid UTF-8, produces
`(Error (file-read-exact! …) "Read exact failed: <utf8-error>")`.
Returns `String`.
**Errors.** I/O error: `"Read exact failed: <io-error-message>"`.
UTF-8 decode error: `"Read exact failed: <utf8-error>"`.

### `file-get-size!`

**Signature.** `(-> FileHandle Number)`
**Semantics.** Returns file size in bytes as a `Number::Integer` atom.
**Errors.** OS error: `"Get size failed: <message>"`.

**Portability.** All fileio operations are OS-dependent. Conformance
tests that touch files MUST be tagged `platform-dependent` and are
exempt from bisimilarity-over-implementations when the implementations
run on different OSes.

**Source reference.** `lib/src/metta/runner/builtin_mods/fileio.rs`.

## 17.3 `json` — JSON encode/decode

**Module name.** `json`

### `json-encode`

**Signature.** `(-> Atom String)`
**Semantics.** Encodes an atom as a JSON string.
**Canonical encoding.**
- `Number` → JSON number (i64 as integer, f64 as float; `u64` is NOT
  supported — raises an encode error).
- `String` → JSON string (escape-encoded; decoded strings are stored
  in their JSON-quoted form internally).
- `True`/`False` → JSON `true`/`false`.
- `null` (symbol) → JSON `null`.
- Expression whose head and tail is a 2-child (key, value) pair
  arrangement at each level → JSON object `{key: value, …}`.
- Expression otherwise → JSON array.
- Symbol atoms → JSON string, prefixed `"sym!:<name>"`.
- Variable atoms → JSON string, prefixed `"var!:<name>"`.
- Grounded atoms other than `Number`/`String`/`Bool`/space → JSON
  string with tagged form (implementation-defined normative tag).

### `json-decode`

**Signature.** `(-> String Atom)`
**Semantics.** Parses a JSON string into an atom, inverting
`json-encode` for the above canonical forms. Decoded strings remain
JSON-quoted internally (this is an HE quirk; see the round-trip
identity below).
**Round-trip.** `(json-decode (json-encode a))` MUST equal `a` for
atoms whose canonical encoding is defined; it is undefined on atoms
outside that domain (e.g., custom grounded atoms).

### `get-value`, `get-keys`, `dict-space`

These MeTTa-defined helpers accompany `json-encode`/`json-decode` in
`json.metta` and are exported from the `json` module:

#### `get-value`

**Signature.** `(-> SpaceType Atom %Undefined%)`
**Semantics.** Given a space representing a JSON object (populated by
`dict-space`), returns the value associated with the given key.

#### `get-keys`

**Signature.** `(-> SpaceType Expression)`
**Semantics.** Given a dict-space, returns an expression of all keys
present.

#### `dict-space`

**Signature.** `(-> Atom SpaceType)`
**Semantics.** Takes an expression of 2-element `(key value)`
children and builds a fresh space populated with those `(key value)`
pairs as **data atoms** (NOT `(: key value)` type-declaration atoms
— an earlier spec draft was incorrect). HE's
`json.metta` elaboration uses `add-reducts` to populate the space,
so each `value` is **evaluated** before insertion; constant atoms
pass through unchanged but `(+ 1 2)` would be inserted as `3`.
Used internally by `json-decode` when decoding objects.

**JSON `null` special-case [N].** The JSON primitive `null` is
represented as the symbol atom `null`. `json-encode` renders the
symbol `null` as the JSON primitive `null` (NOT as `"sym!:null"`),
and `json-decode` produces the symbol `null` from the JSON
primitive. This is a dedicated short-circuit in the encode/decode
functions (`json.rs:174-176`, `:209`) and overrides the generic
symbol-prefix rule above.

**Source reference.** `lib/src/metta/runner/builtin_mods/json.rs`
(Rust side), `lib/src/metta/runner/builtin_mods/json.metta` (MeTTa
helpers).

## 17.4 `das` — distributed atomspace

**Module name.** `das`
**Profile.** Full only (informative for Core).
**Feature gate.** Cargo feature `das` (default-on in HE).

Provides operations to connect to and query a Distributed Atom Space
network (external service). Specified for interface compatibility;
semantics depend on network state and are not deterministic across
runs.

**Space type [N].** Spaces returned by `new-das!` are grounded atoms
of type `DistributedSpace` (§5.4.1). Operations accepting
`SpaceType` accept them by the subtype relation
`(:< DistributedSpace SpaceType)`. A distributed-backed
`DistributedSpace` MAY observe the weakened rule EVENTUAL-L-SPACE
(§21.3.1) rather than L-SPACE (§21.3).

**Distributed-semantics scope [N, spec-3.0.5].** The cross-replica
semantics of §21.3.1 (replica state machine, vector clocks,
EVENTUAL-L-SPACE, `→_hb_DAS`, DAS-CONVERGENCE) are normative for any
implementation providing the `das` feature, but in practice live
inside the underlying transport library (e.g., `metta-bus-client`
from `singnet/das` for HE 0.2.10). The HE `das.rs` module is a thin
RPC shim over that crate; conformance auditors targeting HE MUST
audit the transport library at its pinned commit, not HE source
alone. See §E.9.2(W).

**Type-registration architecture [N, spec-3.0.6].** The DAS ops of
HE 0.2.10 share a single `Arc<Mutex<Properties>>` parameter table
captured at `DasModLoader::load_tokens` time (`das.rs:64-122`).
Operations issuing remote work (`das-join-network!`, `das-services!`,
`das-set-param!`, `das-get-params!`, `das-create-context!`,
`das-evolution!`, `das-link-creation!`) read from this shared table
and do NOT take a `SpaceType` first parameter; the connection
context is implicit. Only `new-das!` returns a `SpaceType` (the
returned grounded space is a handle for kernel-level `add-atom` /
`match` dispatch, NOT for further DAS-op calls). Conforming
implementations MAY choose either pattern (shared-table or explicit
space-handle threading); the externally-observable signatures below
pin the shared-table pattern as normative because it is what HE
registers and what the HE integration test at
`integration_tests/das/test.metta:6,13` relies on (`(das-service-status!
pattern_matching_query)` and `(das-helpers! sleep 2)` are called
without any `&das` argument).

**Eager-I/O note [N, spec-3.0.6].** `new-das!` MAY perform network
I/O at execute time (socket binding within the configured port range,
join-network thread spawn). HE 0.2.10 does both eagerly via
`metta-bus-client::init_service_bus` (`lib.rs:226-247`) and
`ServiceBusSingleton::internal_init` (`service_bus_singleton.rs:60-78`).
Implementations that defer I/O to a separate `das-connect!` op are
conforming if they preserve the externally-observable error
semantics. Conformance tests touching `new-das!` SHOULD tolerate
transient bind/connect failures by retrying or by running with
isolated port budgets. See §E.9.2(DD).

### Operations — per-op specifications

Each DAS operation follows the per-op template of §00.11. Source
references point to `lib/src/metta/runner/builtin_mods/das.rs`.

#### `new-das!`

**Signature.** `(-> Symbol Symbol SpaceType)`
**Arity.** 2. Params: `server-endpoint`, `client-endpoint`
(both symbol atoms carrying endpoint strings).
**Meta-type classification.** Stateful (opens a network connection).
**Semantics.** Establishes a DAS client connection to
`server-endpoint` with self-identifier `client-endpoint`. Returns a
grounded atom of type `DistributedSpace`. The returned space is
owned by the caller; closing is implicit (drop semantics) — there is
no `close-das!` op in HE 0.2.10.
**Non-determinism.** Deterministic success; `Err(ServiceNotAvailable)`
on network failure (propagates as runtime Error atom).
**Errors.** `(Error (new-das! …) "ServiceNotAvailable: <msg>")` on
connection failure (3-element Error; the code is embedded in the
message string, not a separate 4-element form — see T3.44 note).
**Argument-shape compatibility [N, spec-3.0.5].** The signature
`(-> Symbol Symbol SpaceType)` is normative. Implementations MAY
additionally accept Expression atoms whose flat textual form parses
as `host:port[-portRange]`; this widening is permitted as a strict
superset and MUST NOT alter the result for plain Symbol arguments.
HE 0.2.10 implements the widening via its `host_id_from_atom`
helper's `to_string()` coercion (`das.rs:165-166`); see §E.9.2(Z).
**Example.** `!(bind! &das (new-das! "tcp://server:9090" "client-1"))`

#### `das-join-network!`

**Signature.** `(-> (->))`  *(corrected at spec-3.0.6)*
**Arity.** 0. No params; reads the shared connection-params table
populated by the most recent `new-das!` (see §17.4 architectural
note).
**Meta-type classification.** Stateful (initiates a network handshake).
**Semantics.** Triggers join to the network whose endpoint was
configured by the most recent `new-das!`. Blocks until the handshake
completes (success) or the implementation-defined timeout elapses
(failure). Returns `()` on success.
**Non-determinism.** Single result.
**Errors.**
| Error                                                              | When                                              |
|--------------------------------------------------------------------|---------------------------------------------------|
| `(Error (das-join-network!) NetworkUnreachable)`                   | Transport-level peer unreachability (§C.7j)       |
| `(Error (das-join-network!) ServiceNotAvailable)`                  | DAS service not operational at the protocol level |
| `(Error (das-join-network!) "<authentication diagnostic>")`        | Authentication or handshake-level rejection       |
**Side effects.** Establishes a persistent network session; broadcasts
a join event per the §21.3.1 replica protocol.
**Example.** `!(das-join-network!)`
**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:204-240`.

#### `das-services!`

**Signature.** `(-> (->))`  *(corrected at spec-3.0.6)*
**Arity.** 0. No params; reads the shared connection-params table.
**Meta-type classification.** Side-effecting (prints to stdout in HE
0.2.10; future implementations MAY return the listing as a
proper Expression value).
**Semantics.** Enumerates every service registered on the connected
network, in network-defined order. HE 0.2.10 prints the listing to
stdout via `print_services` and returns `()`; the spec leaves the
return shape to the implementation pending a future tightening.
**Non-determinism.** Single result.
**Errors.**
| Error                                              | When                                       |
|----------------------------------------------------|--------------------------------------------|
| `(Error (das-services!) NetworkUnreachable)`       | Transport-level peer unreachability        |
| `(Error (das-services!) ServiceNotAvailable)`      | DAS service not operational                |
**Side effects.** None beyond the optional stdout print.
**Example.** `!(das-services!)`
**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:243-278`.

#### `das-service-status!`

**Signature.** `(-> ServiceName (->))`  *(corrected at spec-3.0.6)*
**Arity.** 1. Param: service-name symbol (HE registers the parameter
type as the symbol `ServiceName` per `das.rs:86`).
**Semantics.** Polls the service bus for the named service's
ownership state. Returns the symbol `(ServiceAvailable: <name>)` on
success.
**Pre-condition.** `new-das!` MUST have been invoked earlier in the
same runner so that `ServiceBusSingleton` is initialized; otherwise
the call surfaces an `(Error … "ServiceBusSingleton not initialized!")`
diagnostic.
**Errors.** `(Error (das-service-status! …) "ServiceNotAvailable:
<name>")` when the service is registered but ownership cannot be
acquired within the implementation-defined poll budget;
`(Error (das-service-status! …) "ServiceNotRegistered: <name>")` when
the service is unknown to the bus.
**Blocking semantics [N, spec-3.0.5].** Implementations MAY block the
calling thread waiting for service ownership to be observed before
declaring `ServiceNotAvailable`. The maximum block duration MUST be
bounded and SHOULD be configurable via a DAS parameter (e.g.,
`service-status-timeout-secs` set through `das-set-param!`).
Implementations that do not block satisfy this clause vacuously.
HE 0.2.10 hardcodes a single 5-second poll; see §E.9.2(AA).
**Example.** `!(das-service-status! pattern_matching_query)`
**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:84-88, 280-320`.

#### `das-set-param!`

**Signature.** `(-> Atom (->))`  *(corrected at spec-3.0.6)*
**Arity.** 1. Param: `(key value)` pair Expression atom.
**Semantics.** Sets the shared-Properties entry `key` to `value`.
Returns `()`.
**Accepted parameter keys [N, spec-3.0.7].** The HE 0.2.10 default
`Properties` table (populated by `Properties::default` at
`metta-bus-client/src/properties.rs:162-205` and amended by
`new-das!` at `das.rs:168-184`) accepts the following 25 keys
across five categories. Authoritative source: `properties.rs:162-205`
for the pinned crate version cited in §E.9.2(W).

*Networking:*

| Key             | Type         | Default                       |
|-----------------|--------------|-------------------------------|
| `HOSTNAME`      | String       | `""`; set by `new-das!` first arg |
| `PORT_LOWER`    | UnsignedInt  | `0`; set by `new-das!` first arg  |
| `PORT_UPPER`    | UnsignedInt  | `0`; set by `new-das!` first arg  |
| `KNOWN_PEER_ID` | String       | `""`; set by `new-das!` second arg|

*Context:*

| Key                                    | Type         | Default     |
|----------------------------------------|--------------|-------------|
| `CONTEXT`                              | String       | `"context"` |
| `USE_CACHE`                            | Bool         | `true`      |
| `ENFORCE_CACHE_RECREATION`             | Bool         | `false`     |
| `INITIAL_RENT_RATE`                    | Double       | `0.50`      |
| `INITIAL_SPREADING_RATE_LOWERBOUND`    | Double       | `0.10`      |
| `INITIAL_SPREADING_RATE_UPPERBOUND`    | Double       | `0.10`      |

*Query:*

| Key                          | Type         | Default  |
|------------------------------|--------------|----------|
| `MAX_ANSWERS` (`max_answers`)| UnsignedInt  | `100`    |
| `MAX_BUNDLE_SIZE`            | UnsignedInt  | `1000`   |
| `COUNT_FLAG`                 | Bool         | `false`  |
| `ATTENTION_UPDATE_FLAG`      | Bool         | `false`  |
| `UNIQUE_ASSIGNMENT_FLAG`     | Bool         | `true`   |
| `POSITIVE_IMPORTANCE_FLAG`   | Bool         | `false`  |
| `POPULATE_METTA_MAPPING`     | Bool         | `true`   |
| `USE_METTA_AS_QUERY_TOKENS`  | Bool         | `true`   |

*Evolution:*

| Key                       | Type         | Default     |
|---------------------------|--------------|-------------|
| `POPULATION_SIZE`         | UnsignedInt  | `100`       |
| `MAX_GENERATIONS`         | UnsignedInt  | `10`        |
| `ELITISM_RATE`            | Double       | `0.09`      |
| `SELECTION_RATE`          | Double       | `0.10`      |
| `TOTAL_ATTENTION_TOKENS`  | UnsignedInt  | `100000`    |

*Link Creation:*

| Key              | Type         | Default |
|------------------|--------------|---------|
| `REPEAT_COUNT`   | UnsignedInt  | `1`     |
| `QUERY_INTERVAL` | UnsignedInt  | `0`     |
| `QUERY_TIMEOUT`  | UnsignedInt  | `0`     |

Implementations MAY accept additional keys; portable code MUST NOT
depend on keys outside this catalog.

**Value parsing rule [N, spec-3.0.7].** HE coerces the value text
via `PropertyValue::parse_str` (`metta-bus-client/src/properties.rs:50-59`)
in this priority order:

1. Literal `"true"` → `Bool(true)`.
2. Literal `"false"` → `Bool(false)`.
3. Parses as `u64` (non-negative integer) → `UnsignedInt`.
4. Parses as `i64` (negative integer) → `Long`.
5. Parses as `f64` (float, including scientific notation) → `Double`.
6. Otherwise → `String`.

This means `(das-set-param! (count_flag true))` coerces to
`Bool(true)` even though the key's default-typed value is `Bool`;
`(das-set-param! (max_answers 50))` coerces to `UnsignedInt(50)`.
Programmers SHOULD pre-format values to match the schema's expected
type to avoid silent coercion to `String` for borderline tokens.
**Errors [N, spec-3.0.5; preferred 4-element form].**
| Error                                                  | When                                          |
|--------------------------------------------------------|-----------------------------------------------|
| `(Error (das-set-param! …) BadDasParam <key-symbol>)`  | Unknown parameter key (§C.7k)                 |
| `(Error (das-set-param! …) IncorrectArgument)`         | Malformed `(key value)` pair (wrong arity, non-Expression) |

HE 0.2.10 emits the unknown-key case as a 3-element message-prefix
form `(Error (das-set-param! …) "DAS Param '<name>' does not
exist")`; see §E.9.2(Y). HE also panics on unparseable value text
via `.unwrap()` at `das.rs:363`; see §E.9.2(CC).
**Example.** `!(das-set-param! (max_answers 100))`
**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:333-376`.

#### `das-get-params!`

**Signature.** `(-> (->))`  *(corrected at spec-3.0.6)*
**Arity.** 0. No params; reads the shared connection-params table.
**Meta-type classification.** Side-effecting (prints to stdout).
**Semantics.** Prints the current `(key value)` pairs for all
configured parameters and returns `()`. The exact stdout format is
implementation-defined.
**Non-determinism.** Single result.
**Errors.**
| Error                                                                | When                                |
|----------------------------------------------------------------------|-------------------------------------|
| `(Error (das-get-params! <args…>) "das-get-params! expects no arguments")` | Any argument supplied (HE strict) |
**Side effects.** Stdout output.
**Example.** `!(das-get-params!)`
**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:378-410`.

#### `das-create-context!`

**Signature.** `(-> String Atom %Undefined%)`  *(corrected at spec-3.0.6)*
**Arity.** 2. Params: context-name (String), schemas-Expression atom
of the form `((query …) (determiner_schema …) (stimulus_schema …))`.
**Meta-type classification.** Stateful (creates remote resources).
**Semantics.** Creates a reasoning context on the network with the
given name and schema configuration; returns the result atom from
the network's context-creation handler.
**Non-determinism.** Single result.
**Errors.**
| Error                                                | When                                |
|------------------------------------------------------|-------------------------------------|
| `(Error (das-create-context! …) NetworkUnreachable)` | Transport-level peer unreachability |
| `(Error (das-create-context! …) ServiceNotAvailable)`| DAS service not operational         |
**Side effects.** Allocates a remote context resource.
**Example.** `!(das-create-context! "query-ctx" ((query (...)) (determiner_schema (...)) (stimulus_schema (...))))`
**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:426-459`.

#### `das-evolution!`

**Signature.** `(-> Atom Atom %Undefined%)`  *(corrected at spec-3.0.6)*
**Arity.** 2. Params: evolution-config Expression of the form
`((query …) (fitness-function …) (correlation-queries …)
(correlation-replacements …) (correlation-mappings …))`,
template Atom.
**Meta-type classification.** Stateful and non-deterministic.
**Semantics.** Performs a network-side evolution / inference step on
the supplied configuration; returns one or more atoms by binding-set
substitution into `template` (multi-result via §07 grounded
`execute_bindings`).
**Non-determinism.** Multi-result; one (template-atom, Bindings) pair
per network-returned binding set.
**Errors.**
| Error                                            | When                                |
|--------------------------------------------------|-------------------------------------|
| `(Error (das-evolution! …) NetworkUnreachable)`  | Transport-level peer unreachability |
| `(Error (das-evolution! …) ServiceNotAvailable)` | DAS service not operational         |
| `(Error (das-evolution! …) IncorrectArgument)`   | Configuration expression malformed  |
**Side effects.** Network round-trip; remote inference resources used.
**Example.** `!(das-evolution! ((query (...)) (fitness-function (...)) (correlation-queries (...)) (correlation-replacements (...)) (correlation-mappings (...))) $template)`
**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:476-513`.

#### `das-link-creation!`

**Signature (intended, normative).** `(-> Atom Atom* %Undefined%)` —
variadic, taking a query atom followed by one or more template atoms.
HE 0.2.10 registers a malformed bare-symbol type
(`Atom::sym("LinkCreationDas")` at `das.rs:530`) which prevents
type-driven dispatch; the applicative path nevertheless accepts the
shape below. *(Signature corrected at spec-3.0.6; see §E.9.2(X).)*
**Arity.** ≥2 (variadic). Params: query atom, one or more template
atoms.
**Meta-type classification.** Stateful (mutates remote atomspace).
**Semantics.** Issues a remote link-creation request asking the
network to instantiate the supplied templates against atoms matching
the query pattern. On success, returns the atom expression
`(das-link-creation! Done)` (NOT Unit; see §E.9.2(EE)). The mutation
participates in the replica state machine of §21.3.1: a new
mutation event with the local replica's incremented vector clock is
broadcast to peers and applied locally before return.
**Non-determinism.** Single result on success.
**Errors.**
| Error                                                  | When                                          |
|--------------------------------------------------------|-----------------------------------------------|
| `(Error (das-link-creation! …) NetworkUnreachable)`    | Transport-level peer unreachability (§C.7j)  |
| `(Error (das-link-creation! …) ServiceNotAvailable)`   | DAS service not operational (§C.7e)          |
| `(Error (das-link-creation! …) IncorrectArgument)`     | Fewer than 2 args                            |
**Side effects.** Network mutation; broadcasts a `(m, VC, i)` tuple
per §21.3.1.2; busy-waits with 100 ms polls until the proxy reports
finished (`metta-bus-client/lib.rs:219-221`).
**Example.**
```
!(das-link-creation! (some-query-pattern) (template-1) (template-2))
```
**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:516-557`.

#### `das-helpers!`

**Signature.** `(-> Atom Atom (->))`
**Arity.** 2. Params: helper-name (Symbol), argument atom.
**Meta-type classification.** Side-effecting (sub-op-dependent).
**Semantics.** Dispatches to a named helper sub-operation. The
canonical sub-op catalog [N, spec-3.0.5]:

| Sub-op  | Argument type | Semantics                                                        |
|---------|---------------|------------------------------------------------------------------|
| `sleep` | Number        | Block the calling thread for that many seconds; returns `()`     |

Implementations MAY register additional helper names; portable code
MUST NOT depend on helpers outside this catalog.
**Non-determinism.** Single result.
**Errors [N, spec-3.0.5].**
| Error                                                                | When                                     |
|----------------------------------------------------------------------|------------------------------------------|
| `(Error (das-helpers! <name> …) "Helper function <name> not found")` | Unknown helper name                      |
| `(Error (das-helpers! sleep <a>) "Invalid duration: <a>")`           | `sleep` argument not parseable as Number |

Note: an unknown helper name MUST produce the error above and MUST
NOT yield `NotReducible` (corrects an earlier spec draft; see
§E.9.2(BB)).
**Side effects.** Sub-op-dependent (`sleep` blocks the calling thread).
**Example.** `!(das-helpers! sleep 2)`
**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs:559-611`.

### Error atoms

See each op's "Errors" line above. The DAS module emits its error
codes as **message-prefixed 3-element** Errors (e.g. `(Error <call>
"ServiceNotAvailable: foo")`), NOT as 4-element code-atom Errors.
Tests matching on DAS errors MUST match the Str message (or use
`if-error` generically).

### `das-barrier!` [N, spec-3.0]

**Signature.** `(-> SpaceType (->))`
**Arity.** 1. Param: DAS space.
**Semantics.** Synchronously blocks until all in-flight mutations from
all replicas have been delivered to the local replica. After
successful return, the local replica's atom-set is consistent with the
union of all mutations issued before the barrier across all replicas.
Returns `()`. See §21.13.5 for the formal cross-replica happens-before
semantics.

**Errors.**
- `(Error (das-barrier! …) NetworkUnreachable)` — peer cannot be
  reached within timeout.
- `(Error (das-barrier! …) ServiceNotAvailable)` — DAS service not
  operational.

**Example.**
```
!(bind! &das (new-das! "tcp://server:9090" "client-1"))
!(add-atom &das (foo 42))
!(das-barrier! &das)
;; After barrier: every replica reflects (foo 42).
```

### Bisimilarity for DAS

**Cross-replica bisimilarity [N, spec-3.0].** Two implementations
connecting to identical DAS networks MUST produce
**eventually-consistent** query results for identical queries
(EVENTUAL-L-SPACE, §21.3.1). Per-query result multi-sets MAY differ
across replicas observed at different times; cross-replica
bisimilarity is required only between configurations that are both
**post-barrier** (i.e., after a successful `das-barrier!` call).

**Conformance test metadata [N, spec-3.0].** Conformance tests
exercising DAS MUST declare a `das_replica_state` flag in their YAML
front-matter, taking one of two values:

- **`converged`** — the test inserts a `das-barrier!` before the
  observation; cross-replica result equality is required.
- **`mid-flight`** — the test deliberately observes pre-barrier state;
  cross-replica result divergence is permitted, and the test passes if
  any convergence-consistent state is observed.

**Implementation gating.** Implementations that do NOT build with the
`das` feature MUST raise a module-load error on `(import! &self das)`.
Conformance tests for the `das` module are exempt for non-DAS
implementations per §20.4.

**Source reference.** `lib/src/metta/runner/builtin_mods/das.rs`.
`das-barrier!` is reserved for a future HE release built with the
`das-mt` Cargo feature; HE 0.2.10 does not implement it.

**Mechanization disclosure [N, spec-3.0.6].** The Coq mechanization
of §21.3.1 in `mechanization/Distributed.v` proves a positional-
disjunction form of clause 2 (`causal_consistency`) and an extension
form of clause 5 (`barrier_extension_via_eventual_delivery`); the
hb-directional refinement of clause 2 and the
VC-bounded refinement of clause 5 are deferred to spec-3.1 along
with the `das_convergence` sigma-equality form (which depends on a
correctly-stated multiset-CRDT commutativity axiom). See the
header of `Distributed.v` for the gap inventory and the audit
record at `README.md` § spec-3.0.6.

## 17.5 `catalog` — module catalog management

**Module name.** `catalog`
**Profile.** Full only.
**Feature gate.** Cargo feature `pkg_mgmt`.

Operations for listing and managing registered modules at runtime.
Each operation takes a catalog-name argument: a catalog-symbol
(e.g., `dirs`, `git`) or one of the distinguished symbols `"all"` or
`"specified-mods"`.

### `catalog-list!`

**Signature.** `(-> Atom (->))`
**Arity.** 1. Param: catalog name symbol.
**Semantics.** Prints the list of modules known to the named catalog
to stdout. `"all"` means all catalogs; `"specified-mods"` means only
modules that appear in the current module's `PkgInfo.deps` (§9.11).
**Errors.** If the catalog name is unrecognised:
`(Error (catalog-list! …) "catalog not found: …")`.

### `catalog-update!`

**Signature.** `(-> Atom (->))`
**Arity.** 1. Param: catalog name symbol.
**Semantics.** Refreshes the named catalog's index from its backing
source (filesystem re-scan, Git pull, etc.). `"all"` updates every
catalog.

### `catalog-clear!`

**Signature.** `(-> Atom (->))`
**Arity.** 1. Param: catalog name symbol.
**Semantics.** Clears the named catalog's cached module artefacts.
`"all"` clears everything.

**Source reference.** `lib/src/metta/runner/builtin_mods/catalog.rs`
(lines 100–180).

## 17.6 `skel` — developer scaffold [I]

**Module name.** `skel`
**Profile.** None (developer aid).

`skel` is a Rust-side built-in that provides a minimal module
skeleton for HE developers authoring new built-in modules. It is
loaded unconditionally from
`lib/src/metta/runner/builtin_mods/mod.rs:19` but its operations are
not normative. Implementations MAY omit `skel` without affecting
conformance.

## 17.7 REPL configuration tokens [I]

HE's REPL (binary `metta-repl`) exposes configuration tokens as
grounded atoms that can be queried from inside MeTTa code:

| Token                      | Type     | Role                                      |
|----------------------------|----------|-------------------------------------------|
| `&ReplPrompt`              | `String` | Plain-text prompt.                        |
| `&ReplStyledPrompt`        | `String` | ANSI-styled prompt.                       |
| `&ReplBracketStyles`       | `String` | ANSI style set for matched brackets.      |
| `&ReplCommentStyle`        | `String` | ANSI style for comments.                  |
| `&ReplVariableStyle`       | `String` | ANSI style for variable atoms.            |
| `&ReplSymbolStyle`         | `String` | ANSI style for symbol atoms.              |
| `&ReplStringStyle`         | `String` | ANSI style for string literals.           |
| `&ReplErrorStyle`          | `String` | ANSI style for error atoms.               |
| `&ReplBracketMatchStyle`   | `String` | ANSI style for matched-bracket highlight. |
| `&ReplHistoryMaxLen`       | `Number` | Max lines kept in REPL history.           |
| `&ReplBracketMatchEnabled` | `Bool`   | Toggle for bracket-match highlighting.    |

These tokens exist only when running under the REPL binary; programs
that reference them in a non-REPL context will fail to parse (the
tokens are not registered). REPL configuration is **not normative**:
cross-REPL conformance is not required. This section is informative
and intended for REPL implementors seeking parity with HE's UX.

Reference: `/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/repl/src/config_params.rs`
lines 10–77.

## 17.8 Profile summary [N]

| Module  | Kernel | Core | Full                               | Feature gate (HE) |
|---------|--------|------|------------------------------------|-------------------|
| random  | No     | No   | Yes                                | —                 |
| fileio  | No     | No   | Yes (with platform exemptions)     | —                 |
| json    | No     | No   | Yes                                | —                 |
| das     | No     | No   | Informative (available-if-network) | `das`             |
| catalog | No     | No   | Informative                        | `pkg_mgmt`        |
| skel    | No     | No   | Non-normative (dev scaffold)       | —                 |

Implementations MAY omit any module that their compile-time feature
flags disable; they MUST still reject `(import! &self <name>)` for
missing modules with a well-formed error (§17 opening paragraph).

## 17.9 Conformance tests [N]

`conformance/T07-integration/` — builtin-module usage tests. Each
module's tests MUST be skippable via profile declaration.
