# Appendix A — BNF Grammar

This appendix is **normative**. It is a condensed grammar distilled from §01
(lexical) and §02 (syntactic).

## A.1 Notation

Extended BNF is used with the following meta-syntax:

- `α | β` — alternation.
- `{ α }` — zero or more repetitions of `α`.
- `[ α ]` — optional occurrence of `α`.
- `( α )` — grouping.
- `'x'` — literal character `x`.
- `α , β` — concatenation.
- `⟨class-name⟩` — a Unicode character class, defined in §A.4.

## A.2 Lexer grammar

```ebnf
TOKEN-STREAM = { TOKEN | WHITESPACE | COMMENT } ;

TOKEN        = OPEN-PAREN | CLOSE-PAREN | VARIABLE | STRING | WORD ;

OPEN-PAREN   = '(' ;
CLOSE-PAREN  = ')' ;

COMMENT      = ';' , { ⟨any-char-except-newline⟩ } ;

WHITESPACE   = ⟨whitespace-char⟩ , { ⟨whitespace-char⟩ } ;

VARIABLE     = '$' , { ⟨var-body-char⟩ } ;
(* var-body-char is any non-whitespace char except '(', ')', '#'.
   It DOES permit ';' — unlike word tokens, variable tokens are NOT
   terminated by ';'; comment recognition is suppressed inside a
   variable name. '#' is reserved for internal ID annotation and a
   literal '#' inside a variable name is a syntax error. *)

STRING       = '"' , { STRING-CHAR } , '"' ;
STRING-CHAR  = ⟨any-char-except-backslash-or-dquote⟩
             | ESCAPE-SEQUENCE ;
ESCAPE-SEQUENCE
             = '\\' , ( "'" | '"' | '\\' | 'n' | 'r' | 't'
                       | HEX-ESCAPE | UNICODE-ESCAPE ) ;
HEX-ESCAPE   = 'x' , HEX-DIGIT , HEX-DIGIT ;
(* The decoded hex value MUST be in [0x00, 0x7F]; values > 0x7F
   are a syntax error. Use UNICODE-ESCAPE for higher code points. *)

UNICODE-ESCAPE
             = 'u' , '{' , HEX-DIGIT , { HEX-DIGIT } , '}' ;
(* The decoded value is a Unicode code point; at most 8 hex digits;
   the code point must be a valid Unicode scalar value. *)

HEX-DIGIT    = '0'..'9' | 'a'..'f' | 'A'..'F' ;

WORD         = ⟨word-start-char⟩ , { ⟨word-body-char⟩ } ;
(* word-start-char is any ⟨non-terminator-char⟩ except '$' and '"'.
   word-body-char is any ⟨non-terminator-char⟩, which PERMITS '"' and '#'
   inside a word (so "foo#bar" is a valid WORD and a single SYMBOL). *)
```

## A.3 Parser grammar

```ebnf
PROGRAM      = { [ DIRECTIVE-MARKER ] , ATOM } ;

DIRECTIVE-MARKER
             = '!' ;
(* The '!' marker is recognized only at top level (i.e. not nested
   inside any EXPRESSION). When present, the ATOM that follows is
   evaluated; when absent, the ATOM is added to the current module's
   space. See §02.3 and §10. *)

ATOM         = SYMBOL-ATOM | VARIABLE-ATOM | GROUNDED-ATOM | EXPRESSION ;

SYMBOL-ATOM  = WORD ;
(* A WORD token becomes a SYMBOL-ATOM iff no tokenizer entry matches
   it; otherwise it becomes the GROUNDED-ATOM produced by the matching
   constructor. See §A.5 for the tokenizer-lookup discipline. *)

VARIABLE-ATOM
             = VARIABLE ;

GROUNDED-ATOM
             = TOKENIZED(WORD) | TOKENIZED(STRING) ;
(* A WORD or STRING token becomes a GROUNDED-ATOM iff a tokenizer
   entry matches; otherwise a WORD becomes a SYMBOL-ATOM (above) and a
   STRING becomes a GROUNDED-ATOM Str via the default string tokenizer.
   The notation TOKENIZED(·) is not a grammar nonterminal but denotes
   the tokenizer-projection function specified in §A.5. *)

EXPRESSION   = OPEN-PAREN , { ATOM } , CLOSE-PAREN ;
```

**Token / atom-kind disambiguation [I].** The productions above mix
two conceptual layers:

1. The **lexical layer** yields TOKENs: `WORD`, `STRING`, `VARIABLE`,
   plus punctuation. Each TOKEN is a flat sequence of characters and
   carries no atom-kind information at lexing time.
2. The **atom-kind layer** assigns each non-variable TOKEN to one of
   `SYMBOL-ATOM` or `GROUNDED-ATOM` by consulting the current
   tokenizer (§A.5, §1.6). The assignment depends on dynamic state
   (which tokenizer entries have been registered — §10.5), not on
   syntactic position.

The grammar here therefore is NOT a context-free grammar in the
standard sense: the choice between `SYMBOL-ATOM` and `GROUNDED-ATOM`
for a given WORD token is a runtime lookup. For mechanization, treat
the grammar as an operational pipeline: lex → tokenizer-lookup →
emit atom; the projection from TOKEN to atom-kind happens at a
single point specified in §A.5.

## A.4 Character classes [N]

- `⟨whitespace-char⟩`: any Unicode scalar value `c` such that Rust's
  `char::is_whitespace(c)` returns true.
- `⟨newline-char⟩`: `U+000A` (LF) or `U+000D` (CR).
- `⟨non-terminator-char⟩`: any Unicode scalar value that is NOT a
  `⟨whitespace-char⟩` and not one of `(`, `)`, `;`.
- `⟨any-char-except-newline⟩`: any Unicode scalar value that is not a
  `⟨newline-char⟩`.
- `⟨any-char-except-backslash-or-dquote⟩`: any Unicode scalar value that
  is not `\\` (`U+005C`) and not `"` (`U+0022`).
- `⟨word-start-char⟩`: any `⟨non-terminator-char⟩` except `$` and `"`.
- `⟨word-body-char⟩`: any `⟨non-terminator-char⟩`.
- `⟨var-body-char⟩`: any Unicode scalar value that is NOT a
  `⟨whitespace-char⟩` and NOT one of `(`, `)`, `#`. Unlike
  `⟨word-body-char⟩`, `⟨var-body-char⟩` DOES permit `;` inside a
  variable name; comment recognition is suppressed inside a variable
  token. See §01.4.3.

## A.5 Tokenizer interaction [N]

The parser calls a **tokenizer** (§01.6) to interpret `WORD` and `STRING`
tokens that have been lexed. The tokenizer is a user-extensible table of
`(regex, constructor)` pairs. When the parser produces a WORD or STRING
token, it:

1. Looks up the token text against the tokenizer's `regex` patterns, in
   **reverse order of registration** (most-recently registered wins).
2. If a match is found, calls the corresponding constructor to produce
   a `GROUNDED` atom.
3. If no match is found:
   - For a `WORD`, the atom is a `SYMBOL` with the token text as its name.
   - For a `STRING`, the atom is the default-string grounded atom
     (represented by the Rust type `hyperon_atom::gnd::str::Str`).

The set of tokenizer regexes in scope when a program is parsed determines
which `WORD`s are `SYMBOL`s and which are `GROUNDED`. This is a
**context-dependent** aspect of the grammar and is discussed in §01.6.

## A.6 Precedence and associativity [N]

MeTTa has **no operator precedence and no associativity**: every compound
expression is written with explicit parentheses. `(f x y)` is the application
of `f` to `x` and `y`; `+` is a symbol like any other and `(+ 1 2)` parses
as the 3-element expression (`+`, `1`, `2`), not as an infix expression.

## A.7 Whitespace and comments outside vs. inside expressions [N]

- At top level, whitespace and comments are interchangeable separators and
  do not produce atoms.
- Inside an expression, whitespace and comments serve as atom separators
  and do not produce atoms.
- A comment runs from `;` to (but not including) the next newline.
- A comment appearing inside a string literal `"..."` is **not** a comment;
  it is part of the string's content.

## A.8 Known parsing ambiguities [N]

The `'!'` character is **only** interpreted as a DIRECTIVE-MARKER when it
appears at the start of a top-level atom (i.e. outside any `EXPRESSION` and
not itself part of a WORD). At any other position (e.g. inside a WORD) it is
a normal character.

Consequence: `!name` at the start of a line parses as the directive
`! name`, whereas `foo!bar` parses as a single WORD `foo!bar`. This
disambiguation rule is part of the **parser**, not the lexer.

## A.9 Bracket matching [N]

Unmatched `)` or unbalanced `(` is a parse error. The error location is
specified as a character range in the source text. Recovery semantics are
implementation-defined, but reporting at least the file, byte offset, and
line/column is required.

## A.10 Example parses [I]

Input:
```
; hello
(= (fac $n) (* $n (fac (- $n 1))))
!(fac 5)
```

Produces two top-level directives:

1. **Add-atom directive.** The expression
   `(= (fac $n) (* $n (fac (- $n 1))))`.
2. **Eval directive.** The expression `(fac 5)`, marked for evaluation.

Input:
```
"line1\nline2"
```

Produces a single `GROUNDED` atom of default string type whose content is
the two-line string `line1` + LF + `line2`.

Input (error):
```
$a#5
```

Produces a parse error `'#' char is reserved for internal usage`.

## A.11 Parse-tree intermediate grammar [N, Full profile]

The parse-tree phase defined in §2.1.1 exposes an ordered tree of
`SyntaxNode` values. This section gives the normative grammar and
the projection rule to atoms.

### A.11.1 `SyntaxNodeType`

```
SyntaxNodeType ::= Comment           ; a ';' run to end-of-line
                 | VariableToken     ; a $-prefixed token
                 | StringToken       ; a "..."-delimited literal
                 | WordToken         ; any other token
                 | OpenParen         ; '(' punctuation
                 | CloseParen        ; ')' punctuation
                 | Whitespace        ; run of one or more whitespace chars
                 | LeftoverText      ; unrecognised/unparseable text
                 | ExpressionGroup   ; '(' children ')'
                 | ErrorGroup        ; unrecoverable-error marker
                 | File              ; top-level sequence of directives (implementation-convenience root)
```

`File` is an implementation-convenience root node; minimal
conforming implementations MAY omit it and instead expose the
top-level as a flat sequence of nodes.

### A.11.2 `SyntaxNode` record

```
SyntaxNode ::= ⟨
  node_type   : SyntaxNodeType,
  src_range   : ByteRange,               ; half-open [start, end) byte offsets
  sub_nodes   : [SyntaxNode],            ; empty for leaf nodes
  parsed_text : Option<String>,          ; VariableToken: the variable name (after '$')
                                         ; WordToken: the token text (after tokenizer substitution)
                                         ; StringToken: the unescaped content
                                         ; Comment/Whitespace/…: absent (None)
  message     : Option<String>,          ; LeftoverText, ErrorGroup: human-readable explanation
  is_complete : Bool                     ; true iff every descendant parsed without error
⟩
```

Leaf-node types (`Comment`, `VariableToken`, `StringToken`,
`WordToken`, `OpenParen`, `CloseParen`, `Whitespace`,
`LeftoverText`) have `sub_nodes = []`. Composite types
(`ExpressionGroup`, `ErrorGroup`, `File`) have zero or more
sub-nodes.

`src_range` is a half-open byte offset range
`[start_offset, end_offset)` into the original source. For leaf
tokens, the range covers exactly that token. For composite nodes,
the range encloses every descendant's range:

```
∀ parent, child ∈ sub_nodes(parent).
  child.src_range ⊆ parent.src_range
```

`is_complete` is `true` iff no descendant is an `ErrorGroup` or
`LeftoverText` node and no descendant has `is_complete = false`.

### A.11.3 Projection `as_atom(tokenizer)`

The projection is a partial function producing at most one atom:

```
as_atom : SyntaxNode × Tokenizer → Result<Option<Atom>, String>
```

The projection rules, case by case on `node_type`:

| `node_type`       | Projection                                                                                                                                                                                                                      |
|-------------------|---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| `Comment`         | `Ok(None)` (no atom).                                                                                                                                                                                                           |
| `Whitespace`      | `Ok(None)`.                                                                                                                                                                                                                     |
| `OpenParen`       | `Ok(None)` (structural; consumed by the enclosing `ExpressionGroup`).                                                                                                                                                           |
| `CloseParen`      | `Ok(None)`.                                                                                                                                                                                                                     |
| `VariableToken`   | `Ok(Some(Atom::var(parsed_text)))` where `parsed_text` is the name after the `$` sigil.                                                                                                                                         |
| `WordToken`       | Look up `parsed_text` via `tokenizer.find_token`. If a match: return `Ok(Some(<constructed>))`. Else: return `Ok(Some(Atom::sym(parsed_text)))`.                                                                                 |
| `StringToken`     | Look up the string-literal tokenizer entry. If none: `Ok(Some(Atom::sym("\""+content+"\"")))` (fallback). If found: apply the constructor with the unescaped content.                                                           |
| `ExpressionGroup` | Recurse on `sub_nodes`, collecting the `Some(a)` results in order into a vector; return `Ok(Some(Atom::expr(children)))`.                                                                                                       |
| `LeftoverText`    | `Err(message.unwrap_or("unparseable text"))`.                                                                                                                                                                                   |
| `ErrorGroup`      | `Err(message.unwrap_or("parse error"))`.                                                                                                                                                                                        |
| `File`            | Not projected to a single atom; instead, iterate children and yield one atom per non-`None` projection.                                                                                                                         |

**Reference.** HE's projection is in
`lib/src/metta/text.rs:191-243` (`SyntaxNode::as_atom`).

### A.11.4 Well-formedness

A parse tree is **well-formed** iff:

1. Every `ExpressionGroup`'s first leaf is an `OpenParen` and its
   last leaf is a `CloseParen`.
2. Every `src_range` is a valid sub-range of the source.
3. Children of a composite are contiguous in source order: the end
   of one child equals the start of the next (or covers an allowed
   whitespace gap).
4. `is_complete` is consistent with the absence of error/leftover
   nodes.

A conforming parse-tree producer MUST produce well-formed trees on
valid input. On invalid input, it MAY produce trees with
`ErrorGroup`/`LeftoverText` markers and `is_complete = false`.
