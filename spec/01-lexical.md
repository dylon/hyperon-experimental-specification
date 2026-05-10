# §01 — Lexical Structure

## 1.1 Source character set [N]

MeTTa source text is a sequence of **Unicode scalar values**, encoded as
UTF-8. The canonical encoding for file storage and transport is UTF-8; any
encoding transformation MUST preserve scalar values.

Scalar values in the range `U+0000`–`U+10FFFF` excluding the surrogate range
`U+D800`–`U+DFFF` are valid. An invalid byte sequence in an input text
stream is a lexical error; implementations SHOULD report the byte offset
and a short diagnostic.

## 1.2 Whitespace [N]

A **whitespace character** is any Unicode scalar value `c` for which
the Rust standard library predicate `char::is_whitespace(c)` returns true.

Whitespace separates tokens but otherwise does not produce an atom. Multiple
consecutive whitespace characters are equivalent to one.

[I] The set returned by `char::is_whitespace` includes U+0009 (tab),
U+000A (LF), U+000B (VT), U+000C (FF), U+000D (CR), U+0020 (SP), U+0085
(NEL), U+200E (LRM), U+200F (RLM), U+2028 (LS), U+2029 (PS), and the full
Unicode White_Space property set. Implementations MAY use their own
equivalent predicate.

## 1.3 Comments [N]

A **comment** begins with an unescaped `;` (U+003B) and extends to, but
does not include, the next U+000A (LF) byte. Implementations MAY consume
trailing U+000D (CR) before the LF (CRLF line endings); a bare U+000D not
followed by U+000A does NOT terminate the comment. (spec-3.0.4: Aligned
with MeTTa HE's `parse_comment` which terminates on LF only — bare-CR
line endings are essentially extinct in modern systems and CRLF works
correctly with LF-termination since the LF still terminates.)

```
; this is a comment
(foo ; comments may appear inside expressions
  1 2)
```

Comments inside string literals are NOT treated as comments; the `;` is
part of the string's text content.

A comment produces no atoms and is equivalent, for atom-producing purposes,
to whitespace.

## 1.4 Tokens [N]

The lexer produces a stream of **tokens** of the following types:

### 1.4.1 Parenthesis tokens [N]

- `OpenParen`: the single character `(` (U+0028).
- `CloseParen`: the single character `)` (U+0029).

These characters may not appear inside a word token. Inside a string
literal, `(` and `)` are part of the string content.

### 1.4.2 String tokens [N]

A string token begins and ends with an unescaped `"` (U+0022, double quote)
character. Its content is the character sequence between the quotes, with
escape sequences expanded according to the following table:

| Escape   | Produces                                                  | Notes                                                                                                |
|----------|-----------------------------------------------------------|------------------------------------------------------------------------------------------------------|
| `\'`     | `'` (U+0027)                                              |                                                                                                      |
| `\"`     | `"` (U+0022)                                              |                                                                                                      |
| `\\`     | `\` (U+005C)                                              |                                                                                                      |
| `\n`     | LF (U+000A)                                               |                                                                                                      |
| `\r`     | CR (U+000D)                                               |                                                                                                      |
| `\t`     | Tab (U+0009)                                              |                                                                                                      |
| `\xHH`   | The Unicode scalar value `0xHH`                           | `H` is `0`-`9`, `a`-`f`, `A`-`F`. Resulting value MUST be in `[0x00, 0x7F]`; otherwise syntax error. |
| `\u{H…}` | Unicode scalar value given by the hex digits inside `{…}` | 1 to 8 hex digits; the resulting value MUST be a valid Unicode scalar (excluding surrogates).        |

**Unknown escape disposition [N].** An unknown escape sequence `\X`
where `X ∉ {', ", \, n, r, t, x, u}` MAY be handled in one of two
ways:

- **Reject as syntax error** (strict mode). Conforming
  implementations adopting this interpretation MUST produce a lexical
  error indicating the offending byte range.
- **Preserve literally** as the two-character sequence `\X`
  (permissive mode). Conforming implementations adopting this
  interpretation MUST include the backslash and the following
  character verbatim in the decoded string content.

The spec does not prescribe which mode a given implementation uses;
conforming programs SHOULD NOT rely on unknown escapes. HE currently
REJECTS unknown escapes as a lexical error with diagnostic
`"Invalid escape sequence"` (informative; see
`lib/src/metta/text.rs:572–574`), i.e. HE implements strict mode.
Conformance test `T01-lexical/032-unknown-escape.metta` accepts either
result.

An unterminated string (no closing `"` before end of input) is a
syntax error in both modes.

**Parsed text.** The *parsed text* of a string token is the raw string
including the opening and closing `"` characters (e.g., `"hello\n"` parses
to the 9-character text `"hello\n"` [raw] or equivalently the 8-character
text `"hello` + LF + `"` [decoded]). The *content* of the string is the
substring between the quotes with escapes decoded.

### 1.4.3 Variable tokens [N]

A variable token begins with `$` (U+0024) and continues with zero or more
characters that are NONE of: whitespace, `(` (U+0028), `)` (U+0029), or
`#` (U+0023).

**Note on `;` inside variables [N].** Unlike word tokens (§1.4.4), a
variable token is NOT terminated by `;` (U+003B, semicolon). The
sequence `$foo;bar` parses as a single variable named `foo;bar`; a
comment cannot start inside a variable name. This is an intentional
asymmetry with word tokens: word tokens terminate on `;` to preserve
comment recognition, whereas variable tokens intentionally extend to
collect the full name. Implementations MUST match this behaviour; see
`T01-lexical/035-variable-semicolon.metta`.

A literal `#` inside a variable name is a **syntax error** with diagnostic
"`'#'` char is reserved for internal usage". Internal variable IDs are
rendered `name#ID` for debugging but cannot be produced by the parser.

**Bare sigil `$` normative disposition [N].** The token `$` with
no name body after the sigil produces a variable atom whose name
is the empty string. The atom is legal in all profiles and has the
following properties:

- Meta-type is `Variable`.
- Two textually-distinct bare `$` tokens parse as **distinct**
  variable atoms at the source level (both have ID = 0 at parse
  time). Subsequent freshening via `make_variables_unique` (§3.3)
  assigns them **independent** fresh IDs; they are not identified.
- The source-level display form of a bare `$` variable is `$` (the
  spec's canonical `name#ID` form elides the name when the name is
  empty and the ID is 0).

Programs SHOULD prefer named variables over bare `$`; using named
variables improves readability and is recommended but not required.
[I] HE does not reject the bare sigil.

### 1.4.4 Word tokens [N]

A word token is a maximal sequence of characters satisfying all of the
following:

- Does not begin with `$` (would be a variable token).
- Does not begin with `"` (would be a string token).
- Every character is a non-whitespace, non-`(`, non-`)`, non-`;` Unicode
  scalar value.

The characters `"` (U+0022) and `#` (U+0023) ARE permitted inside the body
of a word token (second character onwards). This means `foo"bar` and
`foo#bar` are single word tokens. [N]

Implementations MUST treat an initial `#` the same as any other non-leading
`#`: a leading `#` starts a word token.

### 1.4.5 Eval-directive token `!` [N]

The lexer does NOT distinguish `!` from other word-body characters:
`!` is an ordinary character within word tokens (§1.4.4), matching
the `non-whitespace, non-(, non-), non-;` rule. Any sequence like
`!foo`, `!!foo`, `foo!bar` parses as a single WORD token; its
tokenizer lookup produces a symbol atom (unless a registered
tokenizer entry claims the text).

The eval-directive interpretation of `!` is performed at the **runner
level** (§10.2), NOT at the lexer or parser level. The runner checks
each top-level atom for exact equality against the distinguished
`EXEC_SYMBOL` (the symbol `!`); a match causes the runner to
evaluate the *next* top-level atom rather than add it to the current
space. A word token that merely begins with `!` (e.g., the symbol
`!foo`) does NOT trigger eval dispatch because it is not equal to the
bare-`!` symbol.

Consequences [N]:
- `!foo` at top level is a single symbol `!foo`, added to space.
- `! foo` at top level is two atoms (symbol `!`, symbol `foo`); the
  runner evaluates `foo`.
- `!(foo)` at top level is two atoms (symbol `!`, expression `(foo)`);
  the runner evaluates `(foo)`.

See §2.3.1 for the complete dispatch table and rationale.

Rationale [I]: This resolves the tension between allowing `!name` as a
symbol (HE supports this historically and preserves it) and allowing
`!` as a directive marker. The spec disambiguates purely by runner-
level atom identity, not by lexical position.

## 1.5 Whitespace and comment adjacency [N]

Multiple consecutive whitespace characters and/or comments form a single
**lexical gap** that separates tokens. A gap is mandatory between two word
or variable tokens that would otherwise coalesce, and optional around
parenthesis tokens. Inside a string literal, whitespace and `;` are
content, not separators.

## 1.6 The tokenizer [N]

The tokenizer is a **mutable** table of pairs `(regex, constructor)`,
registered in a defined order. When the parser produces a WORD or STRING
token, it consults the tokenizer to decide whether the resulting atom is
a SYMBOL (for a WORD that matches nothing) or GROUNDED.

### 1.6.1 Lookup semantics [N]

The tokenizer maintains an internal ordered list of
`(regex, constructor)` entries, ordered by registration time
(earliest first, latest last). Lookup iterates this list from **most
recently registered** to **least recently registered** — i.e., the
list is traversed in reverse. The **first** entry whose regex
matches the entire input text wins.

**Plain-English summary**: The most recently registered tokenizer
entry that matches a given input text wins.

Given a WORD or STRING token text `t`:

1. Iterate the tokenizer entries from the **most recently registered
   entry** backwards toward the least recently registered.
2. For each entry `(r, c)`, test whether `r` matches the **entire** text
   `t` (not a prefix). If so, invoke `c(t)` to produce an atom and halt.
3. If no entry matches:
   - WORD → produce a SYMBOL atom with name `t`.
   - STRING → produce a GROUNDED atom of the default string type (see §16)
     with content obtained by decoding escapes.

**Rationale [I]**: Reverse-order lookup — consulting the most
recently registered entry first — means that module imports
(§1.6.3), which register imported tokenizer entries AFTER the
importing module's own entries, cause the imported entries to be
consulted FIRST at lookup time. This naturally implements the
"most-recent override" semantic that users expect: new tokenizer
rules shadow old ones.

**Implementation guidance [I]**: HE represents the list as a `Vec`
with `move_back` (append-to-end) and `move_front` (prepend-to-start)
operations. The name `move_back` is misleading at first glance: it
appends to the internal list, which (due to reverse-order lookup)
means the entry is consulted FIRST. Implementations MAY use either
data structure convention provided the observable lookup behaviour
matches "most-recently registered wins".

[I] HE implements the default string tokenizer by registering a regex
`(?s)^".*"$` against the default-string grounded constructor, so the
"STRING with no matching tokenizer entry" path typically does not fire in
practice; it is specified here for completeness in case the default
registration is replaced.

### 1.6.2 Constructor signatures [N]

A constructor has type `String → Result<Atom, String>`. The `Err` branch
signals a tokenizer-level failure; the parser surfaces this as a parse
error with the token's byte range.

### 1.6.3 Token registration order and visibility [N]

Token registrations are **scoped to the current module**. Importing a
module `M` (see §10.5) merges `M`'s tokenizer entries into the importing
module's tokenizer, registered *after* the importing module's own entries.
Because lookup is reverse-order, imported entries are consulted **first**.

`bind!` (§10.7) does NOT add tokenizer entries; it only creates
space atoms.

Tokenizer re-registration of the same regex text is permitted: the most
recent registration wins.

### 1.6.3a Tokenizer ambiguity and tie-breaking [N]

If two different tokenizer entries both match the same input text
`t` (e.g., a user registers an overlapping regex that captures
numeric literals), the reverse-order lookup resolves the
ambiguity: the **most recently registered** entry wins. Earlier
entries are never consulted for inputs covered by a later entry.

This is deterministic: given a fixed registration order,
every input text has a unique (winning-entry, atom) mapping.

**Consequence for tokenizer updates [N]**: Users and library
authors can safely override standard-library tokenizer entries by
registering a replacement after the original. For example,
registering a hex-integer tokenizer `0x[0-9A-Fa-f]+` after the
default integer tokenizer does NOT conflict — the hex regex matches
only inputs beginning with `0x`, and the default integer regex
matches only decimal inputs, so they partition the input space. If
the user instead registered `\d+` (duplicating the default integer
pattern), the new registration would shadow the default — programs
relying on the default would surface the new constructor instead.

### 1.6.4 Standard-library default tokenizer entries [N]

A Core-profile implementation MUST register, at minimum:

- Integer numerals: `[\-\+]?\d+` → integer grounded atom.
- Float numerals: `[\-\+]?\d+\.\d+` and `[\-\+]?\d+(\.\d+)?[eE][\-\+]?\d+`
  → float grounded atom.
- Booleans: `True`, `False` → Bool grounded atoms.
- Strings: `(?s)^".*"$` → default-string grounded atom.
- Current-space token: `&self` → grounded atom referring to the
  currently-evaluating module's primary atomspace (§5.9, §14.6).
  This token is registered when the stdlib is loaded into a module
  (see HE `lib/src/metta/runner/stdlib/mod.rs:82`).

Full details in §13 (numbers), §11.4 (booleans), §16 (strings),
§5.9 (`&self`).

**Note on `&self`'s regex.** HE registers `&self` with an unanchored
regex. Any word token whose text *contains* `&self` as a substring
would match; in practice the tokenizer consults the entry only after
word-boundary splitting, so `&selfextra` parses as a distinct word
token whose text (e.g., `&selfextra`) does not exactly match the
regex's matching behaviour at word-boundary time. Implementations
MAY anchor the regex (`^&self$`) without loss of conformance.

### 1.6.5 Numeric literal grammar — source form [N]

Numeric atoms are produced by the default tokenizer from source
tokens matching the regexes above. The grammar admits:

| Form                      | Regex                                             | Example tokens                 |
|---------------------------|---------------------------------------------------|--------------------------------|
| Integer                   | `[+-]?\d+`                                        | `0`, `42`, `-17`, `+8`         |
| Float (decimal)           | `[+-]?\d+\.\d+`                                   | `3.14`, `-0.5`, `+2.0`         |
| Float (scientific)        | `[+-]?\d+(\.\d+)?[eE][+-]?\d+`                    | `1e10`, `6.022e23`, `-1.5e-10` |

**Not accepted as source tokens [N].** The following do NOT parse
as numeric literals:

- `Inf`, `+Inf`, `-Inf`, `Infinity` — must be produced by arithmetic
  (e.g., `(/ 1.0 0.0)` yields a `Number::Float(f64::INFINITY)` atom).
- `NaN` — must be produced by arithmetic
  (e.g., `(/ 0.0 0.0)` or `(sqrt-math -1.0)`).
- Hexadecimal (`0xFF`), octal (`0o77`), or binary (`0b11`) integer
  literals. These parse as WORD tokens (symbols), not as numbers,
  under the default tokenizer.
- Underscore-grouped digits (`1_000_000`) parse as a WORD (symbol).
- Trailing-decimal-point floats like `3.` — the float regex requires
  at least one digit after the decimal point.

Implementations MAY register additional tokenizer entries to extend
this grammar (e.g., hex literals) as a module-local feature; such
extensions do not affect conformance in the Kernel or Core profile.

## 1.7 Error reporting [N]

Lexical errors MUST include:

1. A human-readable message.
2. The byte range in the source text where the error was detected.

Examples of lexical errors:
- Invalid escape sequence inside a string (in strict mode only; see §1.4.2).
- Unterminated string literal.
- `#` inside a variable name.
- Unexpected `)` at start of input or directly after another close-paren.

### 1.7.1 Error recovery [N, tightened in spec-3.0]

- **Minimum reporting [N].** The parser MUST report at least one
  error for any input that is not lexically and syntactically valid.

- **Normative recovery mode [N, spec-3.0].** A conforming parser MUST
  use **stop-on-first-error** recovery: on the first lexical or
  syntactic error encountered, the parser:
  1. Reports exactly one error entry, identifying the byte range and
     a human-readable message.
  2. Produces an `ErrorGroup` node (§2.1.1) covering the error
     position.
  3. Produces a `LeftoverText` node spanning from the error position
     to EOF, with `is_complete = false`.
  4. Returns `Ok(None)` from any further `parse_to_syntax_tree` calls
     on the same input.

  No further atoms are produced after the first error.

- **Rationale [I, spec-3.0].** Spec-2.x permitted both stop-on-first
  and best-effort recovery as conforming; this was a bisimilarity
  hazard because two conforming parsers could produce different parse
  error streams for the same input, observable through error-atom
  comparison. Spec-3.0 pins to stop-on-first (HE's actual behavior at
  `lib/src/metta/text.rs:466-470`).

- **Best-effort tooling mode [N, optional].** Implementations MAY
  additionally provide a **non-conformance** "best-effort" mode for
  IDE/editor integration, exposed via an implementation-specific
  configuration switch (NOT via MeTTa source). When active, the
  best-effort mode:
  - Is exempt from this section's normative pin.
  - MUST NOT be the default mode.
  - MUST be disabled when running conformance tests (§20).
  Implementations exposing this mode SHOULD document the activation
  switch.

- **Parse-tree error markers.** At Full profile, the parse tree
  (§2.1.1, §A.11) exposes recovery positions via `ErrorGroup` and
  `LeftoverText` nodes with `is_complete = false`; this is the
  mechanism editor tooling uses to surface partial parses.

- **Observable guarantees [N].**
  - Errors are reported in **source-text order** (the single error
    identifies the earliest byte offset of malformed input).
  - The error identifies a non-empty byte range.

**Bisimilarity tightening [N, spec-3.0].** Programs comparing parse
error streams across implementations are now portable. Implementations
that previously offered best-effort recovery in their conformance mode
are non-conformant under spec-3.0; the workaround is to disable
best-effort recovery for the conformance test run.

## 1.8 Non-ASCII and surrogate handling [N]

- Non-ASCII identifiers are allowed in WORD and VARIABLE tokens, provided
  the characters are not whitespace, `(`, `)`, `;`, `$` (start-only), or
  `#` (in variables).
- Surrogate code points (U+D800–U+DFFF) MUST NOT appear as scalar values;
  they are not valid Unicode scalars.

## 1.9 Source reference [I]

- HE lexer/parser: `/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/lib/src/metta/text.rs`
- HE tokenizer: same file, `Tokenizer` type, lines 13–102.
- HE parse_to_syntax_tree: same file, lines 413–443.

## 1.10 Conformance tests [N]

See `conformance/T01-lexical/` for the normative test set. At minimum the
following cases MUST pass for any Kernel-profile implementation:

- Comments at start, middle, end of file.
- Comments inside s-expressions.
- String escapes (all entries in §1.4.2 table).
- Hex escape boundary: `\x7F` accepted, `\xFF` rejected.
- Unicode escape `\u{130AC}` accepted.
- `$` with non-empty name, with empty name, with `#` (rejected).
- Non-ASCII characters in words.
- Directive marker `!` at top level, and `!name` as a single SYMBOL when
  inside an expression.
