#!/usr/bin/env python3
"""Capture .expected.yaml from the reference HE implementation.

Runs HE 0.2.10 (commit 3f76dc46) against a .metta source and emits a
paired .expected.yaml per the §20.2 schema. Reuses the conformance
harness's runner.py for subprocess invocation and stdout parsing.

Per §20.2.1 portability: tests SHOULD match error code atoms, not
implementation-defined message text. This script writes captured
non-portable content with `# REVIEW: ...` markers and supports a
`--strict` mode that aborts when manual review is required.

Usage:
    capture-expected.py path/to/test.metta
    capture-expected.py --dir conformance/T06-stdlib/
    capture-expected.py --target /path/to/metta-repl --dir conformance/T01-lexical/
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path
from typing import List, Optional, Tuple

SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

from conformance_harness.runner import run_target, parse_per_directive_stdout  # noqa: E402


import os


def ensure_he_env() -> None:
    """Augment os.environ so HE's runtime dependencies are reachable.

    Modifies LD_LIBRARY_PATH and PYTHONPATH in-place; idempotent.
    """
    def prepend(var: str, addition: str) -> None:
        existing = os.environ.get(var, "")
        if addition in existing.split(os.pathsep):
            return
        os.environ[var] = (
            f"{addition}{os.pathsep}{existing}" if existing else addition
        )

    prepend("LD_LIBRARY_PATH", DEFAULT_HE_LD_LIBRARY)
    for p in DEFAULT_HE_PYTHONPATH.split(":"):
        prepend("PYTHONPATH", p)

PINNED_HE_COMMIT = "3f76dc460da6961f57f69f6c3e550c59c74ada83"
PINNED_HE_SHORT = "3f76dc46"
DEFAULT_HE_BINARY = (
    "/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/target/release/metta-repl"
)
DEFAULT_HE_REPO = "/home/dylon/Workspace/f1r3fly.io/hyperon-experimental"

# HE 0.2.10 binary requires its companion Python venv (hyperon module) at
# runtime. The build environment's libpython3.12.so.1.0 is supplied via
# pyenv since this Arch system does not ship Python 3.12.
DEFAULT_HE_LD_LIBRARY = (
    "/home/dylon/.pyenv/versions/3.12.12/lib"
)
DEFAULT_HE_PYTHONPATH = (
    "/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/venv/lib/python3.12/"
    "site-packages:/home/dylon/Workspace/f1r3fly.io/hyperon-experimental/python"
)

ERROR_ATOM_RE = re.compile(r"^\s*\(Error\b")


def detect_he_commit(repo_path: Path) -> Optional[str]:
    if not repo_path.exists():
        return None
    try:
        result = subprocess.run(
            ["git", "-C", str(repo_path), "rev-parse", "HEAD"],
            capture_output=True, text=True, check=False, timeout=5,
        )
        if result.returncode == 0:
            return result.stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return None
    return None


def looks_like_error_atom(atom_text: str) -> bool:
    return ERROR_ATOM_RE.search(atom_text) is not None


def split_results_and_errors(
    directives: List[List[str]],
) -> Tuple[List[List[str]], List[str]]:
    """Split each directive's atoms into (non-error results, error atoms).

    §C.2: error atoms are `(Error <atom> <code>)`. The harness puts both
    in the same per-directive result list (HE prints both as result
    atoms). For the .expected.yaml schema, errors live in a top-level
    `errors:` field (multi-set, order-insensitive per §19.1.2).
    """
    cleaned_directives: List[List[str]] = []
    error_atoms: List[str] = []
    for directive in directives:
        kept: List[str] = []
        for atom in directive:
            if looks_like_error_atom(atom):
                error_atoms.append(atom)
            else:
                kept.append(atom)
        cleaned_directives.append(kept)
    return cleaned_directives, error_atoms


def yaml_quote(s: str) -> str:
    """Quote a string for inline YAML.

    Uses single quotes (preserves backslashes) when possible; falls back
    to double quotes with escaping when the content contains single quotes.
    """
    if "'" not in s:
        return f"'{s}'"
    escaped = s.replace("\\", "\\\\").replace('"', '\\"')
    return f'"{escaped}"'


def yaml_block_scalar(s: str, indent: int = 0) -> str:
    """Render a multi-line string as a YAML block scalar (literal style).

    Uses the |- form (chomp trailing newlines, preserve internal layout).
    """
    if not s:
        return "''"
    lines = s.splitlines()
    pad = " " * indent
    body = "\n".join(f"{pad}{line}" for line in lines)
    return "|-\n" + body


def infer_profile_from_path(metta_path: Path) -> str:
    """Infer profile from the test's parent directory."""
    parent = metta_path.parent.name
    profile_map = {
        "T01-lexical": "Kernel",
        "T02-parsing": "Kernel",
        "T03-matching": "Kernel",
        "T04-kernel": "Kernel",
        "T05-typing": "Core",
        "T06-stdlib": "Core",
        "T07-integration": "Full",
        "T08-concurrency": "Full",
    }
    return profile_map.get(parent, "Core")


def emit_expected_yaml(
    directives: List[List[str]],
    error_atoms: List[str],
    stdout: str,
    stderr: str,
    timed_out: bool,
    profile: str,
    section_ref: Optional[str] = None,
    review_markers: bool = True,
) -> str:
    """Build the .expected.yaml content per §20.2 schema."""
    lines: List[str] = []

    if section_ref:
        lines.append(f"# {section_ref}")
    else:
        lines.append(f"# Captured against HE 0.2.10 (commit {PINNED_HE_SHORT})")

    if review_markers and (
        any(looks_like_error_atom_in_text(s) for s in [stdout, stderr])
        or error_atoms
        or stderr.strip()
    ):
        lines.append(
            "# REVIEW-AGAINST-SPEC: confirm error atoms / stderr match spec §X.Y"
        )
        lines.append(
            "# REVIEW: convert message text to error-code form per §20.2.1"
        )

    if directives:
        lines.append("results:")
        for directive in directives:
            if not directive:
                lines.append("  - atoms: []")
            else:
                lines.append("  - atoms:")
                for atom in directive:
                    lines.append(f"      - {yaml_quote(atom)}")
    else:
        lines.append("results: []")

    if stdout:
        lines.append(f"stdout: {yaml_block_scalar(stdout, indent=2)}")
    else:
        lines.append('stdout: ""')

    if stderr:
        lines.append(f"# REVIEW: stderr below contains implementation-defined text")
        lines.append(f"stderr: {yaml_block_scalar(stderr, indent=2)}")
    else:
        lines.append('stderr: ""')

    if error_atoms:
        lines.append("errors:")
        for atom in error_atoms:
            lines.append(f"  - {yaml_quote(atom)}")
    else:
        lines.append("errors: []")

    lines.append(f"terminates: {str(not timed_out).lower()}")
    lines.append(f"profile: {profile}")

    return "\n".join(lines) + "\n"


def looks_like_error_atom_in_text(s: str) -> bool:
    return ERROR_ATOM_RE.search(s) is not None


def capture_one(
    metta_path: Path,
    target_cmd: List[str],
    timeout_sec: int,
    profile: Optional[str],
    section_ref: Optional[str],
    strict: bool,
    review_markers: bool,
) -> Tuple[str, bool]:
    """Capture .expected.yaml content for a single test.

    Returns (yaml_content, requires_review).
    """
    run_res = run_target(target_cmd, str(metta_path.resolve()), timeout_sec=timeout_sec)
    directives = parse_per_directive_stdout(run_res.stdout)
    cleaned_directives, error_atoms = split_results_and_errors(directives)

    if profile is None:
        profile = infer_profile_from_path(metta_path)

    yaml_content = emit_expected_yaml(
        cleaned_directives,
        error_atoms,
        run_res.stdout if False else "",  # stdout: empty by default; tests assert "" unless they verify trace
        "",  # stderr: empty by default for portability per §20.2.1
        run_res.timed_out,
        profile,
        section_ref=section_ref,
        review_markers=review_markers,
    )

    requires_review = bool(error_atoms or run_res.stderr.strip())
    if strict and requires_review:
        raise RuntimeError(
            f"Strict mode: {metta_path} captured non-portable content "
            f"(errors={len(error_atoms)}, stderr={bool(run_res.stderr.strip())}). "
            f"Hand-author this test."
        )
    return yaml_content, requires_review


def capture_dir(
    dir_path: Path,
    target_cmd: List[str],
    timeout_sec: int,
    overwrite: bool,
    strict: bool,
    review_markers: bool,
) -> int:
    """Capture .expected.yaml for every .metta in a directory.

    Returns count of files actually written.
    """
    written = 0
    for metta_path in sorted(dir_path.glob("*.metta")):
        expected_path = metta_path.with_suffix("").with_suffix(".expected.yaml")
        if expected_path.exists() and not overwrite:
            print(f"SKIP (exists): {metta_path.name}", file=sys.stderr)
            continue
        try:
            yaml_content, _ = capture_one(
                metta_path, target_cmd, timeout_sec,
                profile=None, section_ref=None,
                strict=strict, review_markers=review_markers,
            )
            expected_path.write_text(yaml_content)
            print(f"WROTE: {expected_path}", file=sys.stderr)
            written += 1
        except RuntimeError as e:
            print(f"REVIEW NEEDED: {metta_path.name}: {e}", file=sys.stderr)
    return written


def main() -> int:
    parser = argparse.ArgumentParser(
        description=(
            "Capture .expected.yaml from HE 0.2.10 reference. "
            f"Pinned commit: {PINNED_HE_SHORT}."
        ),
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__,
    )
    parser.add_argument(
        "metta_path", nargs="?",
        help="Path to a single .metta file (incompatible with --dir).",
    )
    parser.add_argument(
        "--dir",
        help="Capture every .metta under this directory.",
    )
    parser.add_argument(
        "--target", default=DEFAULT_HE_BINARY,
        help=f"HE binary path (default: {DEFAULT_HE_BINARY}).",
    )
    parser.add_argument(
        "--he-repo", default=DEFAULT_HE_REPO,
        help="HE repository for commit verification.",
    )
    parser.add_argument(
        "--he-commit-override", action="store_true",
        help=(
            "Skip the HE-commit verification check. Use only for "
            "development; conformance captures MUST pin to "
            f"{PINNED_HE_SHORT}."
        ),
    )
    parser.add_argument(
        "--timeout", type=int, default=30,
        help="Per-test timeout in seconds (default: 30).",
    )
    parser.add_argument(
        "--profile", default=None,
        help="Override profile (Kernel/Core/Full); default infers from directory.",
    )
    parser.add_argument(
        "--section-ref", default=None,
        help="Section reference comment for the test (e.g., '§13.2 — division by zero').",
    )
    parser.add_argument(
        "--overwrite", action="store_true",
        help="Overwrite existing .expected.yaml files (default: skip).",
    )
    parser.add_argument(
        "--strict", action="store_true",
        help="Abort if captured content requires manual review (errors/stderr).",
    )
    parser.add_argument(
        "--no-review-markers", action="store_true",
        help="Suppress # REVIEW comments (use only for known-portable tests).",
    )
    parser.add_argument(
        "-o", "--output", default=None,
        help="Output path (single-file mode only). Default: stdout.",
    )
    args = parser.parse_args()

    ensure_he_env()

    if not args.he_commit_override:
        actual = detect_he_commit(Path(args.he_repo))
        if actual is None:
            print(
                f"WARN: cannot read HE commit at {args.he_repo}; "
                "use --he-commit-override to skip.",
                file=sys.stderr,
            )
            return 2
        if actual != PINNED_HE_COMMIT:
            print(
                f"ERROR: HE at {args.he_repo} is at commit {actual[:8]}, "
                f"expected {PINNED_HE_SHORT}. Use --he-commit-override to "
                "force, but generated YAML will not match the pinned baseline.",
                file=sys.stderr,
            )
            return 2

    target_cmd = [args.target]

    if args.dir:
        if args.metta_path:
            print("ERROR: --dir and metta_path are mutually exclusive.",
                  file=sys.stderr)
            return 2
        dir_path = Path(args.dir).resolve()
        if not dir_path.is_dir():
            print(f"ERROR: not a directory: {dir_path}", file=sys.stderr)
            return 2
        written = capture_dir(
            dir_path, target_cmd, args.timeout,
            overwrite=args.overwrite,
            strict=args.strict,
            review_markers=not args.no_review_markers,
        )
        print(f"Captured {written} file(s) under {dir_path}", file=sys.stderr)
        return 0

    if not args.metta_path:
        parser.print_help(sys.stderr)
        return 2

    metta_path = Path(args.metta_path).resolve()
    if not metta_path.is_file():
        print(f"ERROR: not a file: {metta_path}", file=sys.stderr)
        return 2

    yaml_content, _ = capture_one(
        metta_path, target_cmd, args.timeout,
        profile=args.profile,
        section_ref=args.section_ref,
        strict=args.strict,
        review_markers=not args.no_review_markers,
    )

    if args.output:
        Path(args.output).write_text(yaml_content)
        print(f"Wrote {args.output}", file=sys.stderr)
    else:
        sys.stdout.write(yaml_content)

    return 0


if __name__ == "__main__":
    sys.exit(main())
