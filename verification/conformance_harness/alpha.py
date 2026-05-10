"""α-equivalence and multi-set comparison for the conformance harness.

Spec references:
- §04.8.2 α-equivalence of atoms.
- §04.15 Fresh variables in error atoms (α-normalization boundary).
- §19.3 α-equivalence for observations.

α-equivalence quotients out variable IDs. Two atoms are α-equivalent
iff they are equal after renaming variable IDs to a canonical sequence
0, 1, 2, ... in left-to-right traversal order.
"""

from __future__ import annotations

from typing import Any, Dict, List, Tuple
from collections import Counter

from .parser import Atom


def _canonicalize(atom: Any, rename_map: Dict[Tuple[str, int], int]) -> Any:
    """Canonicalize variable IDs in an atom, mutating rename_map.

    Variables are renamed to synthetic form ("_", 0), ("_", 1), ... in
    left-to-right traversal order. Both the original name AND the id
    are dropped from the canonical form, consistent with §4.15's
    normalization to `$_n`.

    This matches the §19.3 observation: variable IDs (and by extension
    fresh-variable names) are not observable; the canonical form only
    preserves the structural identity of each free variable occurrence.
    """
    tag = atom[0]
    if tag == "sym" or tag == "gnd":
        return atom
    if tag == "var":
        # atom is ("var", name, id)
        name = atom[1]
        vid = atom[2]
        key = (name, vid)
        if key not in rename_map:
            rename_map[key] = len(rename_map)
        # Drop the name — use synthetic "_" to mark variables α-equivalent
        # regardless of original source name. Only positional identity
        # (via the canonical id) distinguishes variables.
        return ("var", "_", rename_map[key])
    if tag == "expr":
        # atom is ("expr", (child, child, ...))
        children = atom[1]
        new_children = tuple(_canonicalize(c, rename_map) for c in children)
        return ("expr", new_children)
    raise ValueError(f"Unknown atom tag: {tag!r}")


def canonicalize(atom: Atom) -> Atom:
    """Canonicalize an atom: rename variable IDs to a canonical sequence."""
    rename_map: Dict[Tuple[str, int], int] = {}
    return _canonicalize(atom, rename_map)


def alpha_eq(a: Atom, b: Atom) -> bool:
    """Decide α-equivalence of two atoms (§4.8.2)."""
    return canonicalize(a) == canonicalize(b)


def multiset_eq(xs: List[Atom], ys: List[Atom], *, order_significant: bool = False) -> bool:
    """Decide whether two lists of atoms are equal as multisets modulo α.

    If order_significant is True, the lists must be element-wise
    α-equivalent in order (§19.1.1 "order_significant" flag).
    Otherwise, the multisets of canonicalized atoms must agree.
    """
    if order_significant:
        if len(xs) != len(ys):
            return False
        return all(alpha_eq(x, y) for x, y in zip(xs, ys))

    # Multiset semantics: compare Counters of canonicalized atoms.
    # Atoms as tuples are hashable.
    try:
        cx = Counter(canonicalize(x) for x in xs)
        cy = Counter(canonicalize(y) for y in ys)
        return cx == cy
    except TypeError:
        # Fallback: pairwise matching for un-hashable cases (shouldn't happen
        # with our tuple representation, but be defensive).
        return _multiset_eq_pairwise(xs, ys)


def _multiset_eq_pairwise(xs: List[Atom], ys: List[Atom]) -> bool:
    """Fallback pairwise multiset comparison."""
    if len(xs) != len(ys):
        return False
    remaining = list(ys)
    for x in xs:
        for i, y in enumerate(remaining):
            if alpha_eq(x, y):
                remaining.pop(i)
                break
        else:
            return False
    return not remaining


def error_multiset_eq(xs: List[Atom], ys: List[Atom]) -> bool:
    """Error atoms are always compared as α-multisets, never
    order-significant (§19.1.2)."""
    return multiset_eq(xs, ys, order_significant=False)
