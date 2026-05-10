# §16 — Standard Library: Strings

## 16.1 The `String` type [N]

MeTTa strings are grounded atoms wrapping host-language (Rust) `String`
values. Their type atom is `String`.

### 16.1.1 Literal syntax [N]

A string literal `"…"` is tokenized per §01.4.2. The tokenizer entry
```
regex: `(?s)^".*"$`
constructor: produces a default-string grounded atom.
```
The content of the atom is the decoded string (escapes resolved, quotes
stripped).

### 16.1.2 Display [N]

The `Display` form of a string atom is the original-like form: double-
quoted, with special characters re-escaped. Thus:
```
atom = default string containing "a" + LF + "b"
Display(atom) = "a\nb"
```

#### String escape table [N]

The display form re-escapes the following characters (inverse of the
lexer escape table, §01.4.2):

| Character                      | Escape form           | Notes                                                                      |
|--------------------------------|-----------------------|----------------------------------------------------------------------------|
| `"`                            | `\"`                  | Double-quote.                                                              |
| `\`                            | `\\`                  | Backslash.                                                                 |
| LF (U+000A)                    | `\n`                  | Newline.                                                                   |
| CR (U+000D)                    | `\r`                  | Carriage return.                                                           |
| TAB (U+0009)                   | `\t`                  | Tab.                                                                       |
| `'` (apostrophe)               | `\'`                  | Only required inside character-like contexts; MAY be left bare in strings. |
| Other control (U+0000..U+001F) | `\xHH`                | Hexadecimal byte escape (restricted to 0x00..0x7F).                        |
| Non-ASCII (U+0080+)            | literal or `\u{HHHH}` | Implementation MAY emit literal UTF-8 or Unicode escape.                   |

Null `\0` is NOT emitted by the display form; it is not permitted in
string literals (lexer rejects `\x00`).

### 16.1.3 `atom_to_string` bisimilarity hook [N]

The helper `atom_to_string(a)` is a normative serialisation function
used by `println!` (§15.3), `format-args` (§16.2), and
`print-alternatives!` (§15.3). Its behaviour is:

- If `a` is a `Str`-grounded atom (the default-string grounded type,
  §16.1.1): return the **raw inner content** of the string WITHOUT
  surrounding double quotes and WITHOUT re-escaping. The quotes
  stripped by the tokenizer are not re-added.
- Otherwise (any other atom, including symbols, variables,
  expressions, and non-`Str` grounded atoms): return `Display(a)`
  per §03.10 (structural rendering).

Two implementations that agree on `atom_to_string` for all observable
atoms are bisimilar with respect to stdout/stderr side-effect streams
(§19.1).

**Asymmetry with `trace!` [N].** The stdlib op `trace!` (§15.2)
formats its message via the `Display` trait directly (Rust `{}`),
NOT via `atom_to_string`. For a `Str` atom, `trace!` therefore
produces the quoted form (e.g. `"hello"`), whereas `println!`
produces the raw content (e.g. `hello`). This is an observable
asymmetry that conforming implementations MUST preserve. See §15.3
for additional cross-references.

**Source reference [I].** HE's `atom_to_string` in
`hyperon-atom/src/gnd/str.rs:112-118` implements the `Str`-strip
behaviour; the interpreter uses `Display` for `trace!`
(`lib/src/metta/runner/stdlib/debug.rs:66`).

### 16.1.4 Equality [N]

Two string atoms are equal iff their content strings are equal.

## 16.2 `format-args`

**Signature.** Grounded: `(-> String Expression String)`
**Arity.** 2. Params: format-string, args.
**Meta-type classification.** Pure.
**Evaluation order.** Applicative.
**Kernel elaboration.** Grounded — no MeTTa elaboration.
**Semantics.** Replaces each `{}` placeholder in the format-string
with the `atom_to_string` form (§16.1.3) of the corresponding atom
from args, in order. HE's implementation uses the Rust crate
`dyn-fmt`.

**Leftover placeholders and extra args.** HE's behaviour:
- More `{}` than args: extra placeholders are left **unsubstituted**
  in the output (literal `{}` remains in the result string).
- Fewer `{}` than args: extra args are **ignored**.

Programs that pattern-match on the literal leftover text are not
portable across implementations that differ in `dyn-fmt` behaviour;
conforming implementations MUST follow the above rules.

**Non-determinism.** Deterministic.
**Side effects.** None.
**Errors.** If the first argument is not a `String`:
`(Error (format-args …) IncorrectArgument)` → `NotReducible`.
**Example [N].**
```
!(format-args "Probability of {} is {}%" (head 50))
; ⇒ "Probability of head is 50%"
```
**Conformance tests.** `T06-stdlib/string-format-args-*.metta`.
**Source reference.** `lib/src/metta/runner/stdlib/string.rs`, `FormatArgsOp`.

## 16.3 `sort-strings`

**Signature.** Grounded: `(-> Expression Expression)`
**Arity.** 1
**Meta-type classification.** Pure.
**Evaluation order.** Applicative.
**Kernel elaboration.** Grounded.
**Semantics.** Sorts an expression containing string children in
lexicographic order using Rust's `<` on the contained `String`
values. Stable sort (equal strings preserve their relative order).
**Non-determinism.** Deterministic.
**Errors.** If any child of the argument is not a `String`:
`(Error (sort-strings …) IncorrectArgument)` → `NotReducible`.
**Example [N].**
```
!(sort-strings ("banana" "apple" "cherry"))
; ⇒ ("apple" "banana" "cherry")
```
**Conformance tests.** `T06-stdlib/string-sort-*.metta`.
**Source reference.** `lib/src/metta/runner/stdlib/string.rs`, `sort_strings` grounded function.

## 16.4 Conformance tests [N]

`conformance/T06-stdlib/string-*.metta`.
