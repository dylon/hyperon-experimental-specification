#!/usr/bin/env python3
"""Conformance comparator for MeTTa spec tests.

Compares an implementation's output YAML against a `.expected.yaml` YAML file
using the observational-equivalence rules of spec §19.

Usage:
    compare.py [options] ACTUAL.yaml EXPECTED.yaml

Options:
    --alpha/--no-alpha          compare atoms modulo alpha (default: on)
    --order-sensitive           disable multi-set comparison
    --help                      show help
"""

import sys
import re
import yaml

def normalize_var_ids(atom_str):
    """Strip variable IDs (e.g. $x#42 → $x) to compare modulo alpha."""
    return re.sub(r'\$([A-Za-z_][A-Za-z0-9_\-]*)#\d+', r'$\1', atom_str)

def atom_eq_alpha(a, b):
    """Compare two atoms modulo alpha-equivalence (simplified)."""
    return normalize_var_ids(a) == normalize_var_ids(b)

def multiset_equal(a, b, comparator):
    """Compare two lists as multisets under a custom equality."""
    if len(a) != len(b):
        return False
    b_copy = list(b)
    for item in a:
        matched = None
        for i, other in enumerate(b_copy):
            if comparator(item, other):
                matched = i
                break
        if matched is None:
            return False
        b_copy.pop(matched)
    return True

def compare_results(actual, expected, alpha=True):
    """Compare 'results' sections from actual and expected YAMLs."""
    a = actual.get('results', [])
    e = expected.get('results', [])
    if len(a) != len(e):
        return False, f"Directive count mismatch: {len(a)} vs {len(e)}"

    for i, (a_dir, e_dir) in enumerate(zip(a, e)):
        a_atoms = a_dir.get('atoms', [])
        e_atoms = e_dir.get('atoms', [])
        order_sig = e_dir.get('order_significant', False)
        cmp = atom_eq_alpha if alpha else lambda x, y: x == y
        if order_sig:
            if len(a_atoms) != len(e_atoms) or not all(
                cmp(x, y) for x, y in zip(a_atoms, e_atoms)):
                return False, f"Directive {i}: atoms mismatch"
        else:
            if not multiset_equal(a_atoms, e_atoms, cmp):
                return False, f"Directive {i}: multi-set mismatch"
    return True, "OK"

def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    with open(sys.argv[1]) as f:
        actual = yaml.safe_load(f)
    with open(sys.argv[2]) as f:
        expected = yaml.safe_load(f)

    alpha = '--no-alpha' not in sys.argv

    ok, msg = compare_results(actual, expected, alpha)

    # Compare stdout and stderr verbatim
    if actual.get('stdout', '') != expected.get('stdout', ''):
        ok = False
        msg += "; stdout mismatch"
    if actual.get('stderr', '') != expected.get('stderr', ''):
        ok = False
        msg += "; stderr mismatch"

    # Compare errors (multi-set)
    if not multiset_equal(actual.get('errors', []), expected.get('errors', []),
                          atom_eq_alpha if alpha else lambda x, y: x == y):
        ok = False
        msg += "; errors mismatch"

    # Compare termination
    if actual.get('terminates', True) != expected.get('terminates', True):
        ok = False
        msg += "; termination mismatch"

    print(f"{'PASS' if ok else 'FAIL'}: {msg}")
    sys.exit(0 if ok else 1)

if __name__ == '__main__':
    main()
