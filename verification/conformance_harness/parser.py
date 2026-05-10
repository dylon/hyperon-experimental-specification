"""MeTTa atom parser for the conformance harness.

Parses MeTTa atom text (from YAML) into a tagged tuple representation
used by the alpha-equivalence comparator. This is a minimal parser
sufficient for conformance output comparison; it is NOT a full MeTTa
parser.

Representation:
- ("sym", str)    — a symbol atom
- ("var", str, int)   — a variable atom with name and id (id 0 when unspecified)
- ("expr", tuple_of_atoms) — an expression atom
- ("gnd", str)    — a grounded atom (rendered as its Display form)
"""

from __future__ import annotations

from typing import Any, List

# Atoms are tagged tuples. We use `tuple` as the generic type annotation
# to avoid the lack of refinement typing in Python's Union of tuples.
# Possible shapes:
# - ("sym", name:str)
# - ("var", name:str, id:int)
# - ("expr", children:tuple)
# - ("gnd", display:str)
Atom = tuple  # Any tuple matching one of the shapes above


class ParseError(Exception):
    pass


class Tokenizer:
    def __init__(self, src: str):
        self.src = src
        self.pos = 0

    def peek(self) -> str:
        if self.pos >= len(self.src):
            return ""
        return self.src[self.pos]

    def advance(self) -> str:
        c = self.peek()
        self.pos += 1
        return c

    def skip_ws(self) -> None:
        while self.pos < len(self.src):
            c = self.src[self.pos]
            if c.isspace():
                self.pos += 1
            elif c == ";":
                while self.pos < len(self.src) and self.src[self.pos] != "\n":
                    self.pos += 1
            else:
                break

    def eof(self) -> bool:
        self.skip_ws()
        return self.pos >= len(self.src)


def parse_atom(src: str) -> Atom:
    """Parse a single MeTTa atom from a text representation."""
    t = Tokenizer(src.strip())
    atom = _parse_one(t)
    t.skip_ws()
    if not t.eof():
        raise ParseError(f"Trailing input after atom: {src[t.pos:]!r}")
    return atom


def _parse_one(t: Tokenizer) -> Atom:
    t.skip_ws()
    c = t.peek()
    if c == "":
        raise ParseError("Unexpected EOF")
    if c == "(":
        return _parse_expr(t)
    if c == ")":
        raise ParseError("Unexpected ')'")
    if c == "$":
        return _parse_var(t)
    if c == '"':
        return _parse_string(t)
    return _parse_word(t)


def _parse_expr(t: Tokenizer) -> Atom:
    assert t.advance() == "("
    children: List[Atom] = []
    while True:
        t.skip_ws()
        c = t.peek()
        if c == "":
            raise ParseError("Unclosed expression")
        if c == ")":
            t.advance()
            return ("expr", tuple(children))
        children.append(_parse_one(t))


def _parse_var(t: Tokenizer) -> Atom:
    assert t.advance() == "$"
    name_chars: List[str] = []
    while t.pos < len(t.src):
        c = t.src[t.pos]
        if c.isspace() or c in "()" or c == "#":
            break
        name_chars.append(c)
        t.pos += 1
    var_id = 0
    if t.pos < len(t.src) and t.src[t.pos] == "#":
        t.pos += 1
        id_chars: List[str] = []
        while t.pos < len(t.src) and t.src[t.pos].isdigit():
            id_chars.append(t.src[t.pos])
            t.pos += 1
        if not id_chars:
            raise ParseError("Variable '#' without trailing digits")
        var_id = int("".join(id_chars))
    return ("var", "".join(name_chars), var_id)


def _parse_string(t: Tokenizer) -> Atom:
    assert t.advance() == '"'
    chars: List[str] = []
    while t.pos < len(t.src):
        c = t.src[t.pos]
        if c == '"':
            t.pos += 1
            return ("gnd", '"' + "".join(chars) + '"')
        if c == "\\":
            t.pos += 1
            if t.pos >= len(t.src):
                raise ParseError("Unterminated string escape")
            esc = t.src[t.pos]
            t.pos += 1
            if esc == "n":
                chars.append("\n")
            elif esc == "t":
                chars.append("\t")
            elif esc == "\\":
                chars.append("\\")
            elif esc == '"':
                chars.append('"')
            else:
                chars.append("\\" + esc)
        else:
            chars.append(c)
            t.pos += 1
    raise ParseError("Unterminated string literal")


def _parse_word(t: Tokenizer) -> Atom:
    chars: List[str] = []
    while t.pos < len(t.src):
        c = t.src[t.pos]
        if c.isspace() or c in "()":
            break
        chars.append(c)
        t.pos += 1
    word = "".join(chars)
    if word == "":
        raise ParseError("Empty word token")
    # Heuristic: numeric literals are grounded atoms; others are symbols.
    if _is_number(word) or word in {"True", "False"}:
        return ("gnd", word)
    return ("sym", word)


def _is_number(s: str) -> bool:
    try:
        float(s)
        return True
    except ValueError:
        return False


def parse_atoms(atoms_list: List[str]) -> List[Atom]:
    """Parse a list of atom text representations."""
    return [parse_atom(a) for a in atoms_list]
