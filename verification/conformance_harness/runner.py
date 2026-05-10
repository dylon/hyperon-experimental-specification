"""Subprocess invocation of the target MeTTa implementation.

Spec reference: §20 conformance test harness CLI contract.

The target is invoked as:
    <target> <metta-file>

It reads MeTTa source from <metta-file> and writes:
- stdout: per-directive result lists, one atom per line, directive
  boundaries marked by blank lines.
- stderr: trace output (println!, trace!, print-alternatives!).
- exit 0 on successful execution (any number of Error atoms in results
  is still exit 0; only a runner-level crash produces non-zero exit).

For HE 0.2.10, the target binary is `metta-repl`. For MeTTaTron, it
may be a custom binary or a shim script.
"""

from __future__ import annotations

import subprocess
from dataclasses import dataclass
from typing import List


@dataclass
class RunResult:
    """Raw output of a target invocation."""
    stdout: str
    stderr: str
    exit_code: int
    timed_out: bool


def run_target(target_cmd: List[str], test_file: str, *, timeout_sec: int = 30) -> RunResult:
    """Run the target implementation on a test file.

    Args:
        target_cmd: list of command + flags (e.g., ["metta-repl"] or
            ["python3", "-m", "mettatron", "--cli"]).
        test_file: absolute path to the .metta test file.
        timeout_sec: hard timeout for the subprocess.

    Returns:
        RunResult with stdout/stderr/exit_code and timed_out flag.
    """
    cmd = list(target_cmd) + [test_file]
    try:
        completed = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout_sec,
            check=False,
        )
        return RunResult(
            stdout=completed.stdout,
            stderr=completed.stderr,
            exit_code=completed.returncode,
            timed_out=False,
        )
    except subprocess.TimeoutExpired as e:
        return RunResult(
            stdout=e.stdout.decode("utf-8", errors="replace") if e.stdout else "",
            stderr=e.stderr.decode("utf-8", errors="replace") if e.stderr else "",
            exit_code=-1,
            timed_out=True,
        )


def parse_per_directive_stdout(stdout: str) -> List[List[str]]:
    """Parse per-directive stdout output.

    HE's metta-repl prints one `[atom, atom, ...]` line per `!` directive
    in source order. Each bracketed line is a single directive; blank
    lines and free-form text are ignored as inter-directive padding.

    Returns a list of per-directive result lists (each a list of atom
    text strings).
    """
    directives: List[List[str]] = []
    for line in stdout.splitlines():
        stripped = line.strip()
        if not stripped:
            continue
        if stripped.startswith("[") and stripped.endswith("]"):
            inner = stripped[1:-1].strip()
            if not inner:
                directives.append([])
                continue
            directives.append(_split_top_level_commas(inner))
        # Any other line is treated as side-effect output (println!,
        # banner, etc.) and skipped — it lives in the stdout/stderr
        # stream, not in the per-directive results.
    return directives


def _split_top_level_commas(s: str) -> List[str]:
    """Split on commas at parenthesis-depth 0, preserving quoted strings."""
    result: List[str] = []
    depth = 0
    in_string = False
    escaped = False
    current: List[str] = []
    for c in s:
        if escaped:
            current.append(c)
            escaped = False
            continue
        if in_string:
            current.append(c)
            if c == "\\":
                escaped = True
            elif c == '"':
                in_string = False
            continue
        if c == '"':
            in_string = True
            current.append(c)
            continue
        if c == "(":
            depth += 1
            current.append(c)
            continue
        if c == ")":
            depth -= 1
            current.append(c)
            continue
        if c == "," and depth == 0:
            atom = "".join(current).strip()
            if atom:
                result.append(atom)
            current = []
            continue
        current.append(c)
    tail = "".join(current).strip()
    if tail:
        result.append(tail)
    return result
