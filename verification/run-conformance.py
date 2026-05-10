#!/usr/bin/env python3
"""MeTTa Specification — Conformance Test Harness CLI

Usage:
    python3 run-conformance.py --target metta-repl --profile Kernel
    python3 run-conformance.py --target /path/to/mettatron --profile Full \\
                               --json-report /tmp/report.json

Spec reference: §20 conformance test suite, §19 bisimilarity criterion.
"""

import argparse
import sys
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

from conformance_harness.harness import (  # noqa: E402
    run_profile,
    format_report_json,
    format_report_text,
)


def main() -> int:
    parser = argparse.ArgumentParser(
        description="MeTTa conformance test harness (spec-3.0).",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__,
    )
    parser.add_argument(
        "--target",
        required=True,
        help="Target MeTTa implementation binary (e.g., 'metta-repl' or "
             "'/path/to/mettatron').",
    )
    parser.add_argument(
        "--profile",
        choices=["Kernel", "Core", "Full"],
        default="Kernel",
        help="Conformance profile to run (default: Kernel).",
    )
    parser.add_argument(
        "--sub-profile",
        choices=["ST", "MT-Shared", "MT-Snapshot", "MT-Partitioned"],
        default=None,
        help="Sub-profile for concurrency (default: inferred or ST).",
    )
    parser.add_argument(
        "--conformance-dir",
        default=None,
        help="Path to conformance test directory (default: "
             "../conformance relative to this script).",
    )
    parser.add_argument(
        "--manifest",
        default=None,
        help="Path to profile manifest YAML for expected_failures etc.",
    )
    parser.add_argument(
        "--json-report",
        default=None,
        help="Write JSON report to this path (in addition to stdout text).",
    )
    parser.add_argument(
        "--exit-on-fail",
        action="store_true",
        help="Exit with non-zero status if any test fails "
             "(expected-failures still count as pass).",
    )
    parser.add_argument(
        "--target-args",
        default="",
        help="Extra arguments to pass to the target binary "
             "(space-separated).",
    )
    parser.add_argument(
        "--features",
        default="",
        help="Comma-separated list of features the target provides "
             "(e.g., 'das,fileio,json,random'). Tests requiring absent "
             "features will be skipped. If unset, all features assumed.",
    )
    args = parser.parse_args()

    if args.conformance_dir:
        conf_dir = Path(args.conformance_dir).resolve()
    else:
        conf_dir = (SCRIPT_DIR.parent / "conformance").resolve()

    if not conf_dir.is_dir():
        print(f"ERROR: conformance directory not found: {conf_dir}",
              file=sys.stderr)
        return 2

    target_cmd = [args.target]
    if args.target_args:
        target_cmd.extend(args.target_args.split())

    manifest_path = Path(args.manifest).resolve() if args.manifest else None

    target_features = None
    if args.features:
        target_features = set(f.strip() for f in args.features.split(","))

    report = run_profile(
        conf_dir=conf_dir,
        profile=args.profile,
        target_cmd=target_cmd,
        sub_profile=args.sub_profile,
        manifest_path=manifest_path,
        target_features=target_features,
    )

    print(format_report_text(report))

    if args.json_report:
        with open(args.json_report, "w") as f:
            f.write(format_report_json(report))
        print(f"\nJSON report written to {args.json_report}")

    if args.exit_on_fail and report.failed > 0:
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
