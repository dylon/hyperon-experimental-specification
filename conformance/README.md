# MeTTa Conformance Test Suite

This directory contains the conformance test suite for the MeTTa
Language Specification. Tests are organised into seven categories
matching the spec's outline.

## Test format

Each test is a pair of files:

- `NNN-name.metta` — the MeTTa source to run.
- `NNN-name.expected.yaml` — the expected observations, in YAML.

## Running tests

Invoke the per-implementation test harness with a test directory
and a profile declaration:

```bash
run-metta-conformance --profile Kernel ./T01-lexical
run-metta-conformance --profile Core ./T01-lexical ./T02-parsing …
run-metta-conformance --profile Full ./T01-lexical …
```

## Expected-output YAML schema

```yaml
# Per-directive result lists. Each list is a multi-set of expected
# result atoms for one ! directive in the source. Order within a list
# is not significant by default.
results:
  - atoms: ["3"]                      # directive 1
    order_significant: false           # default
  - atoms: ["(foo 1)", "(bar 2)"]      # directive 2

# Expected stdout content (verbatim).
stdout: ""

# Expected stderr content (verbatim).
stderr: ""

# Expected error atoms (multi-set, order-insensitive).
errors: []

# Whether the program should terminate.
terminates: true

# Minimum profile required to run the test.
profile: "Kernel"    # or "Core" or "Full"

# Optional tags.
tags: []

# Optional ULP-tolerance for Float comparisons.
precision_ulp: 0
```

### Concurrency block (T08 only)

Tests in `T08-concurrency/` add a `concurrency:` block; see
`T08-concurrency/README.md` for the full schema. Implementations
declaring sub-profile ST in their `profile.yaml` MAY skip every
file with a `concurrency:` block (clean diagnostic, not failure).

## Running a single test

Any implementation can run a `.metta` file directly. The harness
compares the output against the paired `.expected.yaml` file using §19's
observational-equivalence rules.

## Adding tests

1. Pick the appropriate `TNN-topic/` directory.
2. Use the next available test number.
3. Write the `.metta` source.
4. Write the `.expected.yaml` YAML.
5. Reference the spec section the test exercises in a top-of-file
   comment.

## Categories

| Directory | Spec section | Profile |
|-----------|-------------|---------|
| `T01-lexical/` | §01 | Kernel |
| `T02-parsing/` | §02 | Kernel |
| `T03-matching/` | §04 | Kernel |
| `T04-kernel/` | §06, §07 | Kernel |
| `T05-typing/` | §08 | Core |
| `T06-stdlib/` | §11–§16 | Core |
| `T07-integration/` | §09, §10, §17, §18 | Full |
| `T08-concurrency/` | §21 | Full + sub-profile MT |

## Normalization rules

Atoms in `.expected.yaml` files are compared modulo:

- α-equivalence (§03.12).
- Multi-set equality for the `results` and `errors` fields.
- Bindings application (§03.11).

Floats are compared bit-exact by default. Use `precision_ulp` to
specify a tolerance.

## Reference implementation

The HE interpreter at commit `3f76dc46` is the reference; it is
expected to pass every test by construction. Bugs in HE vs. the spec
are tracked in `../spec/E-source-map.md §E.9`.
