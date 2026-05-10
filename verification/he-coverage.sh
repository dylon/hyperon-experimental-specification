#!/usr/bin/env bash
# HE → spec coverage check.
#
# Enumerates symbols registered in the MeTTa HE source tree
# (via `register_token`, `grounded_op!`, and `(@doc …)` heads in
# .metta files) and reports any that are NOT present in the spec's
# Appendix B reserved-symbols catalogue.
#
# This is the inverse of symbol-coverage.sh. Output is INFORMATIONAL
# ONLY; the script always exits 0. Implementations of MeTTa that are
# not MeTTa HE may legitimately have private operations that do not
# appear in the spec; conversely, HE may have internal-only helpers
# the spec deliberately does not catalogue.
#
# Environment:
#   HE_ROOT   path to hyperon-experimental checkout
#             (default: /home/dylon/Workspace/f1r3fly.io/hyperon-experimental)

set -eu

SPEC_DIR="$(cd "$(dirname "$0")/../spec" && pwd)"
HE_ROOT="${HE_ROOT:-/home/dylon/Workspace/f1r3fly.io/hyperon-experimental}"

if [ ! -d "$HE_ROOT" ]; then
  echo "HE_ROOT not found: $HE_ROOT"
  echo "Set HE_ROOT environment variable to your hyperon-experimental checkout."
  exit 0
fi

STDLIB_DIR="$HE_ROOT/lib/src/metta/runner/stdlib"
BUILTIN_DIR="$HE_ROOT/lib/src/metta/runner/builtin_mods"

if [ ! -d "$STDLIB_DIR" ] || [ ! -d "$BUILTIN_DIR" ]; then
  echo "Expected HE directories not found under $HE_ROOT"
  exit 0
fi

tmp_he=$(mktemp)
tmp_spec=$(mktemp)
trap "rm -f $tmp_he $tmp_spec" EXIT

# Collect HE-registered symbols.

# 1. Names from `grounded_op!(StructName, "NAME")` — the canonical declaration.
grep -hoE 'grounded_op!\([^,]+,\s*"[^"]+"\)' \
  "$STDLIB_DIR"/*.rs "$BUILTIN_DIR"/*.rs 2>/dev/null | \
  sed -E 's/^grounded_op!\([^,]+,\s*"([^"]+)"\)$/\1/' \
  >> "$tmp_he" || true

# 2. @doc heads from .metta files. Capture `(@doc NAME` where NAME is
#    a non-paren, non-whitespace token. Skip @doc-formal entries that
#    just declare type signatures.
grep -hE '^\(@doc[[:space:]]+[^([:space:]]' \
  "$STDLIB_DIR"/stdlib.metta "$BUILTIN_DIR"/*.metta 2>/dev/null | \
  sed -E 's/^\(@doc[[:space:]]+([^[:space:])]+).*/\1/' \
  >> "$tmp_he" || true

# 3. Function definition heads from .metta files: `(= (NAME ...)`.
grep -hE '^\(=[[:space:]]+\([[:space:]]*[^[:space:])]' \
  "$STDLIB_DIR"/stdlib.metta "$BUILTIN_DIR"/*.metta 2>/dev/null | \
  sed -E 's/^\(=[[:space:]]+\([[:space:]]*([^[:space:])]+).*/\1/' \
  >> "$tmp_he" || true

# Sort and dedupe.
sort -u "$tmp_he" -o "$tmp_he"

# Spec symbols — extract every backtick-quoted identifier from B.
# Allowed first character is broad so single-char operator names
# (`*`, `+`, `-`, `<`, etc.) are captured as well as alphabetic names.
grep -oE '`[a-zA-Z@_=$&!%*+<>/?~^.-][^`]*`|`[a-zA-Z@_=$&!%*+<>/?~^.-]`' \
  "$SPEC_DIR/B-reserved-symbols.md" | \
  sed -E 's/^`(.+)`$/\1/' | \
  sort -u > "$tmp_spec"

echo "=== HE → Spec coverage check (informational) ==="
echo "HE root:  $HE_ROOT"
echo "Spec dir: $SPEC_DIR"
echo "HE symbols collected:    $(wc -l < "$tmp_he")"
echo "Appendix B symbols:      $(wc -l < "$tmp_spec")"
echo

# Match HE symbols against spec, reporting unmatched ones.
unknown_count=0
while IFS= read -r sym; do
  # Skip empty lines.
  [ -z "$sym" ] && continue

  # Direct lookup in spec.
  if grep -Fxq -- "$sym" "$tmp_spec"; then
    continue
  fi

  # Umbrella entries: `das-* (all)`, `file-* (all)`, etc.
  prefix="${sym%%-*}"
  if [ -n "$prefix" ] && [ "$prefix" != "$sym" ]; then
    if grep -Fq -- "${prefix}-*" "$tmp_spec"; then
      continue
    fi
  fi

  # Allowlist: known regex artefacts and internal-only test helpers.
  case "$sym" in
    'True|False'|'(?s)^".*"$'|'\\\\'|'_'*test*) continue ;;
    'some-gnd-atom') continue ;;
    \\\*|\\+|\\-|\\\?|\\.|\\\(|\\\)) continue ;;
    # `skel` module is non-normative per §17.6 (developer scaffold);
    # implementations MAY omit it. Its symbols are not catalogued in B.
    skel-*) continue ;;
    # Underscore-prefixed stdlib helpers are implementation-internal
    # per §11.0.1 and catalogued informatively in §B.5.1. They are
    # intentionally not part of the normative Appendix B.
    _*) continue ;;
  esac

  echo "UNDOCUMENTED: $sym"
  unknown_count=$((unknown_count + 1))
done < "$tmp_he"

echo
echo "Total HE symbols not present in Appendix B: $unknown_count"
echo
echo "Note: undocumented symbols may be (1) legitimate gaps in the spec"
echo "(file an issue), (2) intentional internal helpers (no action), or"
echo "(3) test fixtures (allowlist them in he-coverage.sh)."

# === DAS module symbol audit (spec-3.0.5) ===
# The umbrella-glob `das-*` entry in Appendix B suppresses individual
# DAS-symbol drift warnings above. This explicit audit re-enumerates
# every `register_token(regex(r"..."))` and `register_function(...into())`
# call in das.rs and reports any symbol whose exact name is missing
# from Appendix B's symbol catalog. Drift surfaces here even when the
# umbrella entry would otherwise hide it.
echo
echo "=== DAS module symbol audit ==="
DAS_RS="$BUILTIN_DIR/das.rs"
if [ ! -f "$DAS_RS" ]; then
  echo "DAS source not found: $DAS_RS — skipping audit"
else
  das_undoc=0
  # register_token(regex(r"NAME"))  — most DAS ops use this path.
  # register_function(GroundedFunctionAtom::new(r"NAME".into(), ...))
  # — das-service-status! uses this path.
  {
    grep -oE 'register_token\(regex\(r"[^"]+"\)' "$DAS_RS" | \
      sed -E 's/.*r"([^"]+)".*/\1/'
    grep -oE 'GroundedFunctionAtom::new\([[:space:]]*r"[^"]+"' "$DAS_RS" | \
      sed -E 's/.*r"([^"]+)".*/\1/'
  } | sort -u | while read sym; do
    [ -z "$sym" ] && continue
    if ! grep -Fxq -- "$sym" "$tmp_spec"; then
      # Allow exact name OR umbrella-prefix (e.g. `das-*`).
      prefix="${sym%%-*}"
      if [ -z "$prefix" ] || [ "$prefix" = "$sym" ] || \
         ! grep -Fq -- "${prefix}-*" "$tmp_spec"; then
        echo "DAS-UNDOCUMENTED: $sym"
        das_undoc=$((das_undoc + 1))
      fi
    fi
  done
  echo "DAS audit: $(grep -cE 'register_token\(regex\(r"das-' "$DAS_RS" || echo 0) tokens registered, $(grep -cE 'register_function\(GroundedFunctionAtom::new\([[:space:]]*r"das-' "$DAS_RS" || echo 0) grounded functions"
fi

# === Appendix H drift check (spec-3.0) ===
echo
echo "=== Appendix H ↔ HE stdlib.metta drift check ==="

HE_STDLIB="$STDLIB_DIR/stdlib.metta"
SPEC_H="$SPEC_DIR/H-stdlib-metta.md"

if [ ! -f "$HE_STDLIB" ]; then
  echo "HE stdlib.metta not found: $HE_STDLIB"
elif [ ! -f "$SPEC_H" ]; then
  echo "Appendix H not found: $SPEC_H"
else
  # Extract the bundled MeTTa code from Appendix H's fenced code block.
  # The code block is the first ```metta ... ``` fence.
  tmp_h=$(mktemp)
  trap "rm -f $tmp_he $tmp_spec $tmp_h" EXIT
  awk '
    /^```metta$/ {in_block=1; next}
    /^```$/ {if (in_block) {in_block=0; exit}; next}
    in_block {print}
  ' "$SPEC_H" > "$tmp_h"

  # Diff against HE.
  if diff -q "$HE_STDLIB" "$tmp_h" > /dev/null 2>&1; then
    echo "✓ Appendix H matches HE stdlib.metta byte-for-byte."
    he_md5=$(md5sum "$HE_STDLIB" | cut -d' ' -f1)
    h_md5=$(md5sum "$tmp_h" | cut -d' ' -f1)
    echo "  MD5 (both):     $he_md5"
  else
    echo "✗ DRIFT DETECTED between Appendix H and HE stdlib.metta:"
    he_md5=$(md5sum "$HE_STDLIB" | cut -d' ' -f1)
    h_md5=$(md5sum "$tmp_h" | cut -d' ' -f1)
    he_lines=$(wc -l < "$HE_STDLIB")
    h_lines=$(wc -l < "$tmp_h")
    echo "  HE  MD5:        $he_md5  ($he_lines lines)"
    echo "  Spec MD5:       $h_md5  ($h_lines lines)"
    echo
    echo "First 40 lines of unified diff (HE → Appendix H):"
    diff -u "$HE_STDLIB" "$tmp_h" | head -40
    echo
    echo "If the drift is intentional (HE bug fix, new feature), update"
    echo "Appendix H by re-bundling stdlib.metta and bumping the spec."
    echo "If the drift is unintentional (Appendix H out of date), report"
    echo "to the spec maintainers."
  fi
fi

exit 0
