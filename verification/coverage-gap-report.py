#!/usr/bin/env python3
"""Coverage gap report: spec ↔ conformance corpus.

Extracts the canonical surfaces from the spec —
- Appendix B reserved symbols (`spec/B-reserved-symbols.md`),
- §06 kernel rule labels `E-NAME` (`spec/06-kernel-semantics.md`),
- §C.10.1 error-code atoms (`spec/C-errors.md`) —
and diffs each against the conformance/T0*/ corpus, reporting per-category
covered/missing lists.

Output format: YAML written to stdout (or the path given by `-o`).

Usage:
    python3 verification/coverage-gap-report.py
    python3 verification/coverage-gap-report.py --output gap-report.yaml
    python3 verification/coverage-gap-report.py --spec-dir spec --conformance-dir conformance
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path
from typing import Dict, List, Set, Tuple

SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_SPEC_DIR = SCRIPT_DIR.parent / "spec"
DEFAULT_CONF_DIR = SCRIPT_DIR.parent / "conformance"

# Appendix B uses backtick-fenced symbol cells. Extract bare symbols.
APPB_SYMBOL_RE = re.compile(r"^\|\s*`([^`]+)`", re.MULTILINE)

# §06 rule labels: E-FOO-BAR-... in fence lines or inline.
KERNEL_RULE_RE = re.compile(r"\bE-[A-Z][A-Z0-9-]+\b")

# §C.10.1 roster lives inside a single fenced code block. Each line is
# either a comment (`;`) or a declaration `(: NAME (-> ... ErrorDescription))`
# or `(: NAME ErrorDescription)`.
ERROR_DECL_RE = re.compile(r"^\s*\(:\s+([A-Z][A-Za-z0-9_]*)\s+")

# In test source, references to a symbol look like word boundaries.
# We compose per-symbol regex on demand.

CONF_DIRS = [
    "T01-lexical",
    "T02-parsing",
    "T03-matching",
    "T04-kernel",
    "T05-typing",
    "T06-stdlib",
    "T07-integration",
    "T08-concurrency",
]


def extract_appendix_b_symbols(spec_dir: Path) -> List[str]:
    """Return the (deduplicated) list of reserved symbols from Appendix B.

    Skips placeholder rows (those whose first cell is a meta-pattern like
    `(-> A₁ … Aₙ R)`) and entries with whitespace inside backticks (which
    indicates a documentation phrase, not a symbol).
    """
    appb = spec_dir / "B-reserved-symbols.md"
    if not appb.is_file():
        return []
    text = appb.read_text()
    symbols: List[str] = []
    seen: Set[str] = set()
    for match in APPB_SYMBOL_RE.finditer(text):
        sym = match.group(1)
        if " " in sym or "(" in sym or "…" in sym:
            continue
        if sym in seen:
            continue
        seen.add(sym)
        symbols.append(sym)
    return symbols


def extract_kernel_rules(spec_dir: Path) -> List[str]:
    """Return the (deduplicated, sorted) list of kernel rule labels."""
    kernel = spec_dir / "06-kernel-semantics.md"
    if not kernel.is_file():
        return []
    text = kernel.read_text()
    rules = set(KERNEL_RULE_RE.findall(text))
    rules.discard("E-AUDIT-")  # extraction artefact (incomplete name)
    return sorted(rules)


def extract_error_codes(spec_dir: Path) -> List[str]:
    """Return the (sorted) list of §C.10.1 error-code atom names."""
    errors_md = spec_dir / "C-errors.md"
    if not errors_md.is_file():
        return []
    text = errors_md.read_text()
    # Find the §C.10.1 fenced block. Anchor on the heading.
    marker = "C.10.1 Complete roster"
    idx = text.find(marker)
    if idx < 0:
        return []
    region = text[idx:]
    fence_open = region.find("```")
    if fence_open < 0:
        return []
    fence_close = region.find("```", fence_open + 3)
    if fence_close < 0:
        return []
    block = region[fence_open + 3 : fence_close]
    codes: Set[str] = set()
    for line in block.splitlines():
        match = ERROR_DECL_RE.match(line)
        if match:
            codes.add(match.group(1))
    return sorted(codes)


def index_test_corpus(conf_dir: Path) -> Dict[str, List[Path]]:
    """Map each conformance category to its list of test files.

    Includes both `.metta` (test sources) and `.expected.yaml` (expected
    observations) so that error-code names declared only in YAML are
    counted as covered.
    """
    index: Dict[str, List[Path]] = {}
    for d in CONF_DIRS:
        dir_path = conf_dir / d
        if not dir_path.is_dir():
            index[d] = []
            continue
        files: List[Path] = []
        files.extend(sorted(dir_path.glob("*.metta")))
        files.extend(sorted(dir_path.glob("*.expected.yaml")))
        index[d] = files
    return index


def grep_corpus_collect(targets: List[str], files: List[Path]) -> Tuple[Set[str], Set[str]]:
    """Single-pass scan of `files` checking each line for any target.

    Returns (covered, missing). Reads each file once and uses a single
    `in` check per target — much faster than re-reading per target on
    large corpora (~1400 .metta files).
    """
    covered: Set[str] = set()
    target_set = list(targets)
    for f in files:
        try:
            data = f.read_text()
        except (OSError, UnicodeDecodeError):
            continue
        # Early-exit per file: only check targets not yet covered.
        for t in target_set:
            if t not in covered and t in data:
                covered.add(t)
        if len(covered) == len(target_set):
            break
    missing = set(target_set) - covered
    return covered, missing


def per_category_symbol_coverage(
    symbols: List[str], corpus: Dict[str, List[Path]],
) -> Dict[str, Dict[str, List[str]]]:
    """For each Tnn directory, list which symbols appear / are missing."""
    per_cat: Dict[str, Dict[str, List[str]]] = {}
    for d, files in corpus.items():
        covered, missing = grep_corpus_collect(symbols, files)
        per_cat[d] = {
            "covered": sorted(covered),
            "missing": sorted(missing),
        }
    return per_cat


def render_yaml(report: dict) -> str:
    """Render the report as YAML without depending on PyYAML's dump quirks."""
    lines: List[str] = []

    def emit_section(name: str, body: dict, indent: int = 0) -> None:
        pad = "  " * indent
        lines.append(f"{pad}{name}:")
        for k, v in body.items():
            if isinstance(v, dict):
                emit_section(k, v, indent + 1)
            elif isinstance(v, list):
                pad2 = "  " * (indent + 1)
                if not v:
                    lines.append(f"{pad2}{k}: []")
                else:
                    lines.append(f"{pad2}{k}:")
                    for item in v:
                        quoted = str(item).replace("'", "''")
                        lines.append(f"{pad2}  - '{quoted}'")
            else:
                lines.append(f"{'  ' * (indent + 1)}{k}: {v}")

    lines.append(f"# Coverage gap report")
    lines.append(f"summary:")
    for k, v in report["summary"].items():
        lines.append(f"  {k}: {v}")
    lines.append("")

    for sec_name in ("kernel_rules", "appendix_b_symbols", "error_codes"):
        section = report.get(sec_name, {})
        emit_section(sec_name, section)
        lines.append("")

    if "per_category" in report:
        emit_section("per_category", report["per_category"])

    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Coverage gap report: spec ↔ conformance corpus.",
    )
    parser.add_argument("--spec-dir", default=str(DEFAULT_SPEC_DIR),
                        help="Spec directory (default: ../spec).")
    parser.add_argument("--conformance-dir", default=str(DEFAULT_CONF_DIR),
                        help="Conformance directory (default: ../conformance).")
    parser.add_argument("-o", "--output", default=None,
                        help="Output path (default: stdout).")
    parser.add_argument("--no-per-category", action="store_true",
                        help="Suppress per-Tnn directory breakdown.")
    args = parser.parse_args()

    spec_dir = Path(args.spec_dir).resolve()
    conf_dir = Path(args.conformance_dir).resolve()

    if not spec_dir.is_dir():
        print(f"ERROR: not a directory: {spec_dir}", file=sys.stderr)
        return 2
    if not conf_dir.is_dir():
        print(f"ERROR: not a directory: {conf_dir}", file=sys.stderr)
        return 2

    print(f"Scanning spec: {spec_dir}", file=sys.stderr)
    symbols = extract_appendix_b_symbols(spec_dir)
    rules = extract_kernel_rules(spec_dir)
    errors = extract_error_codes(spec_dir)

    print(
        f"  Appendix B: {len(symbols)} symbols, "
        f"§06: {len(rules)} rules, "
        f"§C.10.1: {len(errors)} error codes",
        file=sys.stderr,
    )

    print(f"Scanning corpus: {conf_dir}", file=sys.stderr)
    corpus = index_test_corpus(conf_dir)
    total_tests = sum(len(v) for v in corpus.values())
    print(f"  Total .metta files: {total_tests}", file=sys.stderr)

    all_files: List[Path] = []
    for files in corpus.values():
        all_files.extend(files)

    rule_covered, rule_missing = grep_corpus_collect(rules, all_files)
    sym_covered, sym_missing = grep_corpus_collect(symbols, all_files)
    err_covered, err_missing = grep_corpus_collect(errors, all_files)

    summary = {
        "appendix_b_total": len(symbols),
        "appendix_b_covered": len(sym_covered),
        "appendix_b_missing": len(sym_missing),
        "kernel_rules_total": len(rules),
        "kernel_rules_covered": len(rule_covered),
        "kernel_rules_missing": len(rule_missing),
        "error_codes_total": len(errors),
        "error_codes_covered": len(err_covered),
        "error_codes_missing": len(err_missing),
        "tests_total": total_tests,
    }

    report: Dict[str, dict] = {
        "summary": summary,
        "kernel_rules": {
            "covered": sorted(rule_covered),
            "missing": sorted(rule_missing),
        },
        "appendix_b_symbols": {
            "covered": sorted(sym_covered),
            "missing": sorted(sym_missing),
        },
        "error_codes": {
            "covered": sorted(err_covered),
            "missing": sorted(err_missing),
        },
    }

    if not args.no_per_category:
        report["per_category"] = per_category_symbol_coverage(symbols, corpus)

    yaml_text = render_yaml(report)

    if args.output:
        Path(args.output).write_text(yaml_text)
        print(f"Wrote {args.output}", file=sys.stderr)
    else:
        sys.stdout.write(yaml_text)

    # Brief human-readable summary on stderr.
    print(
        f"\nGAP SUMMARY (printed to stderr):\n"
        f"  Kernel rules:   covered {len(rule_covered)}/{len(rules)}, "
        f"missing {len(rule_missing)}\n"
        f"  Appendix B:     covered {len(sym_covered)}/{len(symbols)}, "
        f"missing {len(sym_missing)}\n"
        f"  Error codes:    covered {len(err_covered)}/{len(errors)}, "
        f"missing {len(err_missing)}",
        file=sys.stderr,
    )

    return 0


if __name__ == "__main__":
    sys.exit(main())
