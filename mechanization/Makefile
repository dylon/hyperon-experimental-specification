# MeTTa Specification — Rocq Mechanization
# Build with: make
#
# Per CLAUDE.md, for memory-safe Rocq compilation use:
#   systemd-run --user --scope -p MemoryMax=96G -p CPUQuota=1800% \
#     -p IOWeight=30 -p TasksMax=200 make -j1

COQC ?= coqc
COQDEP ?= coqdep
COQ_MAKEFILE ?= coq_makefile

all: Makefile.coq
	$(MAKE) -f Makefile.coq

Makefile.coq: _CoqProject
	$(COQ_MAKEFILE) -f _CoqProject -o Makefile.coq

clean:
	if [ -f Makefile.coq ]; then $(MAKE) -f Makefile.coq clean; fi
	rm -f Makefile.coq Makefile.coq.conf
	find . -name '*.vo' -delete
	find . -name '*.vok' -delete
	find . -name '*.vos' -delete
	find . -name '*.glob' -delete
	find . -name '.*.aux' -delete

.PHONY: all clean check-no-admit

# Verification: ensure no Admitted/Axiom-as-shortcut appears.
# Per spec-3.0 user constraint, only citable axioms are permitted.
# This script checks that every Axiom in the codebase has a citation
# comment of the form "(* AXIOM-CITE: §X.Y.Z ... *)".
check-no-admit:
	@echo "Checking no Admitted in any .v file..."
	@if grep -rn 'Admitted\.' *.v Examples/*.v 2>/dev/null; then \
		echo "FAIL: Admitted found"; exit 1; \
	else \
		echo "OK: no Admitted"; \
	fi
	@echo "Checking each Axiom has a citation..."
	@for f in $$(find . -name '*.v'); do \
		grep -nE '^Axiom ' $$f | while read line; do \
			lineno=$$(echo "$$line" | cut -d: -f1); \
			prev=$$(sed -n "$$((lineno-1))p" $$f); \
			if ! echo "$$prev" | grep -q 'AXIOM-CITE:'; then \
				echo "FAIL: $$f:$$lineno: Axiom without preceding AXIOM-CITE comment"; \
				exit 1; \
			fi; \
		done; \
	done
	@echo "OK: every Axiom has a citation"
