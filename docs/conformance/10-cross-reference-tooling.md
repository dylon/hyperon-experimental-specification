# 10 — Cross-Reference Tooling

The verification harness contains three integrity scripts
that complement the conformance tests by checking
**spec / HE consistency**: that every symbol the spec
mentions is defined and used; that every HE-registered
symbol is catalogued; and that Appendix H matches HE's
`stdlib.metta` byte-for-byte.

These scripts run separately from the conformance harness
and produce different output formats. Together with the
conformance run, they constitute the full integrity check.

---

## 10.1 The three scripts

```
   ┌────────────────────────────────────────────────────────┐
   │                                                        │
   │  xref-check.sh                                         │
   │     • Every (§NN.M) reference resolves                 │
   │     • Strict failure (exits non-zero on broken refs)   │
   │                                                        │
   │  symbol-coverage.sh        spec → HE direction         │
   │     • Every Appendix B symbol is referenced elsewhere  │
   │       in the spec body                                 │
   │     • Strict failure                                   │
   │                                                        │
   │  he-coverage.sh            HE → spec direction         │
   │     • Every HE-registered symbol appears in Appendix B │
   │     • INFORMATIONAL only (always exits 0)              │
   │     • Includes Appendix H ↔ HE stdlib.metta drift check│
   │                                                        │
   └────────────────────────────────────────────────────────┘
```

All three live in `verification/`. None of them runs MeTTa
code; they are pure text-processing scripts.

---

## 10.2 `xref-check.sh`

### 10.2.1 What it checks

Every cross-reference of the form `§NN`, `§NN.M`,
`§NN.M.K`, `§A.B` (etc.) in the spec must resolve to an
existing section.

### 10.2.2 How it works

1. **Collect defined sections.** For each spec file:
   - Extract the chapter ID from the filename (e.g.
     `06-kernel-semantics.md` → chapter `06`; `A-bnf-grammar.md`
     → chapter `A`).
   - Scan all H2+ headings (`## 1.5.1 ...`) for
     subsection labels.
   - Emit each as `§NN.M.K` (numeric) or `§X.Y` (letter)
     in normalised form (zero-padded for numerics).

2. **Collect referenced sections.** Scan all spec files for
   `§…`-form references with `grep -oE '§[0-9A-F]+(\.[0-9]+)*'`.

3. **Diff.** Anything in *referenced* but not in *defined*
   is unresolved.

### 10.2.3 Output

Either `OK`, or a list of unresolved references (e.g.
`§99.4`, `§04.99`).

### 10.2.4 When it runs

- During PR review (manual or CI).
- Before each spec release.
- After any large change to the spec body.

It is fast (seconds for the full spec) and cheap to run
often.

---

## 10.3 `symbol-coverage.sh` (spec → HE)

### 10.3.1 What it checks

Every reserved symbol listed in `spec/B-reserved-symbols.md`
must appear in **at least one** spec file other than B.
The premise: a symbol mentioned in B but never *defined* or
*used* anywhere else is a stale entry.

### 10.3.2 How it works

1. Extract every backtick-quoted symbol from
   `B-reserved-symbols.md`:
   ```
   `eval` `chain` `unify` `cons-atom` `+` `if` ...
   ```
2. For each symbol, search every other spec file. If the
   symbol appears in zero files, it is unreferenced.
3. Report unreferenced symbols.

### 10.3.3 Output

Lines like:

```
UNREFERENCED: `frobnicate`
UNREFERENCED: `wibble`
Total unreferenced symbols: 2
```

Or, if all symbols are referenced:

```
=== Checking that each symbol in Appendix B is referenced elsewhere ===
Total unreferenced symbols: 0
```

### 10.3.4 When it runs

Same as `xref-check.sh`: PR review, before release, after
large changes to Appendix B.

### 10.3.5 What it catches

- A symbol declared in Appendix B but never spec'd
  anywhere → either remove from B or add to a chapter.
- A typo in B (e.g., `cdr-aotm` instead of `cdr-atom`).
- Stale B entries from a removed feature.

---

## 10.4 `he-coverage.sh` (HE → spec)

### 10.4.1 What it checks

Every symbol HE registers (via `grounded_op!`,
`register_token`, `@doc` heads, MeTTa function definitions
in `stdlib.metta`) is checked against Appendix B. Symbols
present in HE but missing from B are reported.

This is **informational only** — HE may have internal-only
helpers the spec deliberately does not catalogue, and the
spec may catalogue symbols not yet in HE (e.g., for future
features).

### 10.4.2 How it works

1. **Collect HE symbols** from
   `lib/src/metta/runner/stdlib/*.rs`,
   `lib/src/metta/runner/stdlib/stdlib.metta`,
   `lib/src/metta/runner/builtin_mods/*.{rs,metta}`:
   - `grounded_op!(StructName, "NAME")` declarations.
   - `(@doc NAME ...)` heads.
   - `(= (NAME ...) ...)` function definition heads.
2. **Collect spec symbols** from
   `spec/B-reserved-symbols.md` (backtick-quoted).
3. **Diff.** Symbols in HE but not B are reported.

### 10.4.3 Output

Always exits 0. Reports something like:

```
=== HE → Spec coverage check (informational) ===
HE root:  /home/.../hyperon-experimental
Spec dir: /home/.../metta-specification/spec
HE symbols collected:    187
Appendix B symbols:      164

Symbols in HE but not in Appendix B:
  _internal-helper-1
  _experimental-op-2
  legacy-name
```

### 10.4.4 When it runs

- During PR review when Appendix B is touched.
- When evaluating spec coverage of a new HE feature.
- Periodically to catch spec drift.

### 10.4.5 What it catches

- HE adds a new operation; the spec needs to add it (or
  decide it is intentionally out of scope).
- HE renames an operation; the spec is now stale.
- An internal HE helper accidentally became user-facing
  and should be moved out of `_`-prefix.

---

## 10.5 The Appendix H ↔ HE `stdlib.metta` drift check

`he-coverage.sh` includes a final check (later in the
script): byte-for-byte comparison of `spec/H-stdlib-metta.md`'s
embedded source against HE's `lib/src/metta/runner/stdlib/stdlib.metta`.

**Why it matters.** Appendix H is normative: a conforming
implementation must load this exact file. If HE updates
`stdlib.metta` and the spec's Appendix H is not also
updated, the spec describes a different stdlib than what HE
ships. Per `spec/H-stdlib-metta.md §H.2` (drift policy), the
two must be kept in sync.

The check uses MD5 + unified-diff to flag any divergence. On
divergence, the script reports the diff so a maintainer can
decide whether to update Appendix H, file an §E.9
discrepancy, or fix HE.

---

## 10.6 The orchestrator: `verify-all.sh`

`verification/verify-all.sh` runs all four:

```bash
#!/usr/bin/env bash
echo "=== Cross-reference integrity ==="
bash xref-check.sh

echo "=== Symbol coverage (spec → HE direction) ==="
bash symbol-coverage.sh

echo "=== HE → spec coverage (informational) ==="
bash he-coverage.sh

echo "=== Conformance tests ==="
bash run-conformance.sh Core

echo "Done."
```

(See [`11-orchestrator-and-mechanization-check.md`](11-orchestrator-and-mechanization-check.md)
for the full orchestrator including `check-mechanization.sh`.)

`verify-all.sh` is the canonical "is the spec in good
shape?" check. Run it before any release.

---

## 10.7 Output interpretation

### 10.7.1 `xref-check.sh` failure

Output:

```
Unresolved references:
  §99.4
  §04.99
```

Triage:

- Search the spec for `§99.4` and `§04.99`. They are likely
  typos.
- Fix the typo (or add the missing section, depending on
  intent).
- Re-run.

### 10.7.2 `symbol-coverage.sh` failure

Output:

```
UNREFERENCED: `wibble`
Total unreferenced symbols: 1
```

Triage:

- Look for `wibble` in `B-reserved-symbols.md`.
- Decide: is `wibble` real (spec'd elsewhere as a typo) or
  stale (should be removed)?
- Fix and re-run.

### 10.7.3 `he-coverage.sh` informational output

Output:

```
Symbols in HE but not in Appendix B:
  experimental-quantum-op
  _internal-helper
```

Triage (no action needed for the first run; informational):

- Is `experimental-quantum-op` worth specifying? File an
  issue.
- `_internal-helper` is correctly underscore-prefixed; the
  spec deliberately excludes such helpers.

### 10.7.4 Appendix H drift output

Output:

```
DIFF between spec/H-stdlib-metta.md (embedded) and HE stdlib.metta:
  --- spec
  +++ he
  @@ -242,3 +242,5 @@
  +(= (new-op $x) ...)
```

Triage:

- HE has added a new function. Decide:
  - Update Appendix H to include it; bump spec PATCH /
    MINOR.
  - File §E.9 entry; spec deliberately diverges.

---

## 10.8 What these scripts do NOT catch

- **Semantic divergence.** A symbol can be in both Appendix
  B and HE, with different semantics. These scripts only
  check *names*. Semantic conformance is the job of the
  conformance harness.
- **MeTTa-level bugs.** A test that should pass but fails
  is not caught here. Use the conformance harness for that.
- **Type mismatches.** A symbol's signature in the spec
  differing from HE's is not caught. The conformance suite
  exercises this through behavioural tests.

These scripts are **integrity** checks (does the spec
internally hang together; does it line up with HE's
*surface*); the harness is the **conformance** check (does
behavioural reality match).

---

## 10.9 What to read next

- **Run all checks at once.** Go to
  [`11-orchestrator-and-mechanization-check.md`](11-orchestrator-and-mechanization-check.md).
- **Author tests for new features after Appendix B
  changes.** Go to
  [`07-authoring-tests.md`](07-authoring-tests.md).
- **Manage spec versioning when these scripts flag drift.**
  Go to
  [`../specification/11-versioning-and-extension.md`](../specification/11-versioning-and-extension.md).
