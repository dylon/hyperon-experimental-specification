"""Main test-loop harness for the conformance suite.

Spec reference: §20 conformance test suite, §19 bisimilarity criterion.

Reads conformance YAML files, invokes the target implementation, and
compares observable outputs against expected. Honors:
- `order_significant` and `bindings_modulo_alpha` per-result flags.
- `expected_failures` tracked in profile manifests (HE-known-bugs).
- Profile declarations (Kernel/Core/Full × ST/MT-Shared/...).

Outputs a JSON summary report per profile.
"""

from __future__ import annotations

import json
import re
import yaml
from dataclasses import dataclass, field, asdict
from pathlib import Path
from typing import List, Optional, Set, Tuple

from .parser import parse_atoms
from .alpha import multiset_eq, error_multiset_eq
from .runner import run_target, parse_per_directive_stdout

ERROR_ATOM_RE = re.compile(r"^\s*\(Error\b")


@dataclass
class TestCase:
    """A single conformance test."""
    test_file: Path
    expected_file: Path
    expected: dict       # parsed YAML
    profile: str         # Kernel | Core | Full
    sub_profile: Optional[str] = None  # ST | MT-Shared | MT-Snapshot | MT-Partitioned
    das_replica_state: Optional[str] = None  # converged | mid-flight (spec-3.0, §17.4)
    features: Optional[List[str]] = None  # per-test feature requirements
    orphan_reason: Optional[str] = None  # set when .metta has no .expected.yaml


@dataclass
class TestResult:
    """Outcome of running one test."""
    test_id: str
    status: str          # pass | fail | skip | expected_failure
    reason: str = ""
    stdout_actual: str = ""
    stderr_actual: str = ""


@dataclass
class ProfileReport:
    """Aggregate report for a profile run."""
    profile: str
    sub_profile: Optional[str]
    target: str
    passed: int = 0
    failed: int = 0
    skipped: int = 0
    expected_failures: int = 0
    results: List[TestResult] = field(default_factory=list)


PROFILE_DIRS = {
    "Kernel": ["T01-lexical", "T02-parsing", "T03-matching", "T04-kernel"],
    "Core":   ["T01-lexical", "T02-parsing", "T03-matching", "T04-kernel",
               "T05-typing", "T06-stdlib"],
    "Full":   ["T01-lexical", "T02-parsing", "T03-matching", "T04-kernel",
               "T05-typing", "T06-stdlib", "T07-integration",
               "T08-concurrency"],
}
# T08-concurrency tests are loaded under Full profile but per-test
# sub_profile and features filtering ensures they only run when
# applicable (e.g., DAS tests require sub_profile MT-* and feature
# `das`; otherwise skipped).


def discover_tests(conf_dir: Path, profile: str) -> List[TestCase]:
    """Find all conformance tests for the given profile.

    .metta files lacking a paired .expected.yaml are surfaced as
    orphan TestCases (skipped at run time with a clear reason)
    rather than being silently dropped — so unfinished tests appear
    in reports.
    """
    dirs = PROFILE_DIRS.get(profile, [])
    tests: List[TestCase] = []
    for d in dirs:
        dir_path = conf_dir / d
        if not dir_path.is_dir():
            continue
        for mt_file in sorted(dir_path.glob("*.metta")):
            exp_file = mt_file.with_suffix("").with_suffix(".expected.yaml")
            if not exp_file.exists():
                tests.append(TestCase(
                    test_file=mt_file,
                    expected_file=exp_file,
                    expected={},
                    profile=profile,
                    orphan_reason="missing .expected.yaml",
                ))
                continue
            try:
                with open(exp_file) as f:
                    expected = yaml.safe_load(f) or {}
            except yaml.YAMLError as e:
                tests.append(TestCase(
                    test_file=mt_file,
                    expected_file=exp_file,
                    expected={},
                    profile=profile,
                    orphan_reason=f"malformed expected.yaml: {e}",
                ))
                continue
            tests.append(TestCase(
                test_file=mt_file,
                expected_file=exp_file,
                expected=expected,
                profile=expected.get("profile", profile),
                sub_profile=expected.get("sub_profile"),
                das_replica_state=expected.get("das_replica_state"),
                features=expected.get("features"),
            ))
    return tests


def load_expected_failures(profile_manifest: Path) -> Set[str]:
    """Load expected-failures from an optional profile manifest."""
    if not profile_manifest.exists():
        return set()
    try:
        with open(profile_manifest) as f:
            manifest = yaml.safe_load(f) or {}
        return set(manifest.get("expected_failures", []))
    except yaml.YAMLError:
        return set()


def _split_directive_errors(
    directives: List[List[str]],
) -> Tuple[List[List[str]], List[str]]:
    """Split each directive's atoms into (non-error results, error atoms).

    HE's stdout interleaves error atoms with non-error result atoms.
    The .expected.yaml schema separates them: results[i].atoms is the
    multi-set of non-error atoms for directive i, while errors is a
    global multi-set of error atoms across all directives (§19.1.2).
    """
    cleaned: List[List[str]] = []
    errors: List[str] = []
    for directive in directives:
        kept: List[str] = []
        for atom in directive:
            if ERROR_ATOM_RE.search(atom):
                errors.append(atom)
            else:
                kept.append(atom)
        cleaned.append(kept)
    return cleaned, errors


def compare_results(expected: dict, actual_directives: List[List[str]],
                    actual_stdout: str, actual_stderr: str,
                    actual_timed_out: bool) -> tuple[bool, str]:
    """Compare actual output against expected per §19 / §20.2.

    Compares all five components of the observation tuple:
    - per-directive non-error results (multi-set, modulo α)
    - global error multi-set (modulo α; §19.1.2 always order-insensitive)
    - stdout (verbatim, ordered string)
    - stderr (verbatim, ordered string; only checked if expected non-empty)
    - terminates (boolean)

    Returns (pass, reason).
    """
    cleaned_directives, actual_errors = _split_directive_errors(actual_directives)

    # `results:` defaults to [] in the YAML schema, but a test asserting
    # `errors: [...]` without populating `results:` implicitly means
    # "every directive has empty non-error results". Auto-fill to match
    # the actual directive count when unspecified.
    expected_results_raw = expected.get("results", None)
    if expected_results_raw is None or expected_results_raw == []:
        expected_results = [
            {"atoms": [], "order_significant": False}
            for _ in cleaned_directives
        ]
    else:
        expected_results = expected_results_raw

    if len(cleaned_directives) != len(expected_results):
        return False, (
            f"result-count mismatch: expected {len(expected_results)} "
            f"directives, got {len(cleaned_directives)}"
        )

    for i, (exp_dir, act_dir) in enumerate(zip(expected_results, cleaned_directives)):
        order_sig = exp_dir.get("order_significant", False)
        exp_atoms_text = exp_dir.get("atoms", [])

        try:
            exp_atoms = parse_atoms([str(a) for a in exp_atoms_text])
            act_atoms = parse_atoms(act_dir)
        except Exception as e:
            return False, f"parse failure in directive {i}: {e}"

        if not multiset_eq(exp_atoms, act_atoms, order_significant=order_sig):
            return False, (
                f"directive {i} atoms mismatch: "
                f"expected {exp_atoms_text}, got {act_dir}"
            )

    # Errors: multi-set α-equivalence (§19.1.2). Some legacy tests put
    # raw parser-error strings in `errors:` (e.g., 'parse error: ...');
    # these are not (Error …) atoms. Compare those by string equality
    # while still α-comparing the well-formed atoms.
    expected_errors_text = [str(e) for e in expected.get("errors", []) or []]
    exp_atom_errors: List[str] = []
    exp_string_errors: List[str] = []
    for e in expected_errors_text:
        stripped = e.strip()
        if stripped.startswith("("):
            exp_atom_errors.append(stripped)
        else:
            exp_string_errors.append(stripped)

    if exp_string_errors:
        # Legacy format: bare parser-error strings. Compare against
        # actual stderr verbatim — HE prints these to stderr, not as
        # Error atoms in stdout.
        for s in exp_string_errors:
            if s not in actual_stderr:
                return False, (
                    f"errors mismatch: expected stderr to contain {s!r}, "
                    f"got stderr {actual_stderr!r}"
                )
        # If the test ONLY uses bare-string errors, we've satisfied
        # the errors check; skip atom comparison.
        if not exp_atom_errors:
            pass
        else:
            try:
                exp_errors = parse_atoms(exp_atom_errors)
                act_errors = parse_atoms(actual_errors)
            except Exception as e:
                return False, f"parse failure in errors: {e}"
            if not error_multiset_eq(exp_errors, act_errors):
                return False, (
                    f"errors mismatch: expected {exp_atom_errors}, "
                    f"got {actual_errors}"
                )
    else:
        try:
            exp_errors = parse_atoms(exp_atom_errors)
            act_errors = parse_atoms(actual_errors)
        except Exception as e:
            return False, f"parse failure in errors: {e}"
        if not error_multiset_eq(exp_errors, act_errors):
            return False, (
                f"errors mismatch: expected {exp_atom_errors}, "
                f"got {actual_errors}"
            )

    # Termination (§19.1.5).
    expected_terminates = expected.get("terminates", True)
    actual_terminates = not actual_timed_out
    if expected_terminates != actual_terminates:
        return False, (
            f"terminates mismatch: expected {expected_terminates}, "
            f"got {actual_terminates}"
        )

    # Stdout: verbatim ordered string per §19.1.4. Default expected
    # is "" — check only if the test explicitly specifies non-empty.
    expected_stdout = expected.get("stdout", "")
    if expected_stdout and expected_stdout != actual_stdout:
        return False, (
            f"stdout mismatch: expected {expected_stdout!r}, "
            f"got {actual_stdout!r}"
        )

    # Stderr: verbatim ordered string per §19.1.4. Many existing tests
    # leave this as the default ""; trace-emitting tests opt in by
    # specifying the expected content. We only check when the test
    # explicitly asserts non-empty stderr.
    expected_stderr = expected.get("stderr", "")
    if expected_stderr and expected_stderr != actual_stderr:
        return False, (
            f"stderr mismatch: expected {expected_stderr!r}, "
            f"got {actual_stderr!r}"
        )

    return True, ""


SUB_PROFILE_RANK = {"ST": 0, "MT-Shared": 1, "MT-Snapshot": 2, "MT-Partitioned": 3}


def _sub_profile_supported(test_sp: str, target_sp: str) -> bool:
    """Return True iff a target with sub-profile target_sp can run a
    test demanding sub-profile test_sp.

    Per §21.2: a target conforms at its declared sub-profile and every
    weaker one. ST targets cannot run MT-* tests. MT-Snapshot targets
    can run MT-Shared tests (snapshot is strictly stronger).
    """
    if test_sp == target_sp:
        return True
    return SUB_PROFILE_RANK.get(target_sp, 0) >= SUB_PROFILE_RANK.get(test_sp, 0)


def run_test(test: TestCase, target_cmd: List[str], *,
             expected_failures: Set[str],
             target_features: Optional[Set[str]] = None,
             target_sub_profile: str = "ST") -> TestResult:
    """Run a single conformance test and return its result.

    target_features: features the target implementation declares
        (e.g., {"das", "fileio", "json", "random"}). Tests requiring
        a feature absent from this set are skipped. If None, all
        features are assumed available (legacy behaviour).

    target_sub_profile: sub-profile declared by the target
        ({"ST","MT-Shared","MT-Snapshot","MT-Partitioned"},
        default "ST"). Tests with a stronger sub_profile are skipped
        per §21.2.
    """
    test_id = f"{test.test_file.parent.name}/{test.test_file.stem}"
    is_he_expected_failure = test_id in expected_failures

    if test.orphan_reason:
        return TestResult(
            test_id=test_id,
            status="skip",
            reason=test.orphan_reason,
        )

    # Sub-profile gating (§20.2.0, §21.2).
    if test.sub_profile and not _sub_profile_supported(
        test.sub_profile, target_sub_profile,
    ):
        return TestResult(
            test_id=test_id,
            status="skip",
            reason=(
                f"sub_profile {test.sub_profile} not supported by "
                f"target {target_sub_profile}"
            ),
        )

    # Per-test feature gating (spec-3.0 §0.3 feature gates).
    if test.features and target_features is not None:
        missing = set(test.features) - target_features
        if missing:
            return TestResult(
                test_id=test_id,
                status="skip",
                reason=f"required features not provided by target: {sorted(missing)}",
            )

    # DAS-mid-flight tests skip on non-DAS targets (spec-3.0 §17.4).
    # On DAS targets, mid-flight tests are run but with relaxed
    # cross-replica result equality (single-replica pass criterion).
    if test.das_replica_state == "mid-flight":
        if target_features is not None and "das" not in target_features:
            return TestResult(
                test_id=test_id,
                status="skip",
                reason="das_replica_state=mid-flight requires DAS feature",
            )

    run_res = run_target(target_cmd, str(test.test_file.resolve()), timeout_sec=30)

    if run_res.timed_out:
        status = "fail"
        if is_he_expected_failure:
            status = "expected_failure"
        return TestResult(
            test_id=test_id,
            status=status,
            reason="timeout",
            stderr_actual=run_res.stderr,
        )

    directives = parse_per_directive_stdout(run_res.stdout)
    passed, reason = compare_results(
        test.expected, directives,
        run_res.stdout, run_res.stderr, run_res.timed_out,
    )

    if passed:
        return TestResult(test_id=test_id, status="pass",
                          stdout_actual=run_res.stdout,
                          stderr_actual=run_res.stderr)

    status = "expected_failure" if is_he_expected_failure else "fail"
    return TestResult(
        test_id=test_id,
        status=status,
        reason=reason,
        stdout_actual=run_res.stdout,
        stderr_actual=run_res.stderr,
    )


def run_profile(conf_dir: Path, profile: str, target_cmd: List[str],
                sub_profile: Optional[str] = None,
                manifest_path: Optional[Path] = None,
                target_features: Optional[Set[str]] = None) -> ProfileReport:
    """Run all tests in a profile and return an aggregate report.

    target_features: features the target implementation provides
        (e.g., {"das", "fileio", "json", "random"}). When supplied,
        tests requiring absent features are skipped rather than failed.
        See §0.3 (feature gates) and §20.4 (manifest extension).
    """
    tests = discover_tests(conf_dir, profile)
    expected_failures = load_expected_failures(
        manifest_path or (conf_dir / f"profile-{profile.lower()}.yaml"))

    report = ProfileReport(
        profile=profile,
        sub_profile=sub_profile,
        target=" ".join(target_cmd),
    )

    for test in tests:
        result = run_test(test, target_cmd,
                          expected_failures=expected_failures,
                          target_features=target_features,
                          target_sub_profile=sub_profile or "ST")
        report.results.append(result)
        if result.status == "pass":
            report.passed += 1
        elif result.status == "fail":
            report.failed += 1
        elif result.status == "expected_failure":
            report.expected_failures += 1
        else:
            report.skipped += 1

    return report


def format_report_json(report: ProfileReport) -> str:
    """Format the report as JSON (for programmatic consumption)."""
    return json.dumps(asdict(report), indent=2, default=str)


def format_report_text(report: ProfileReport) -> str:
    """Format the report as human-readable text."""
    lines = [
        "=" * 60,
        f"Conformance Test Report",
        f"  Profile:      {report.profile}",
        f"  Sub-profile:  {report.sub_profile or 'ST'}",
        f"  Target:       {report.target}",
        "=" * 60,
        f"  Passed:              {report.passed}",
        f"  Failed:              {report.failed}",
        f"  Expected-failures:   {report.expected_failures}",
        f"  Skipped:             {report.skipped}",
        "",
    ]
    if report.failed > 0:
        lines.append("Failures:")
        for r in report.results:
            if r.status == "fail":
                lines.append(f"  FAIL {r.test_id}")
                if r.reason:
                    lines.append(f"       {r.reason}")
    return "\n".join(lines)
