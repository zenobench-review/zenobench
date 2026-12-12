PYTHON ?= python3
ifeq ($(shell uname),Darwin)
FIGURE_ENV ?= DYLD_FALLBACK_LIBRARY_PATH=/opt/homebrew/lib:/usr/local/lib
endif
FIGURE_PYTHON ?= $(FIGURE_ENV) $(PYTHON)
JOBS ?= 8
LEAN = lean
OUT = out
ZENO = solver/build/release/zeno
CHECK = lean/.lake/build/bin/zeno-check
SITE_URL ?= https://zenobench-review.github.io/zenobench/
REPO_URL ?= https://github.com/zenobench-review/zenobench

.PHONY: help all build lean certificates paper examples numbers binding planners coverage selection e14 website companion

help:
	@echo "make build          solver (zeno) and the Lean checker (zeno-check, zeno-front)"
	@echo "make lean           Lean build with warnings as errors, and the axiom check"
	@echo "make certificates   check the 222 certificates with zeno check and zeno-check"
	@echo "make paper          regenerate every number, table and figure in $(OUT)/ and compare with paper/"
	@echo "make planners       rescore the raw planner outputs and recompute S1"
	@echo "make coverage       recompute S3 (counts and check times) in $(OUT)/S3"
	@echo "make selection      rerun the selection rule and compare with construction/selection (about 30 min)"
	@echo "make e14            small rerun of the price-bound experiment (ZS_E14_INSTANCES, default 20)"
	@echo "make website        build the website and the companion into docs/"
	@echo "make all            build lean certificates paper planners coverage"
	@echo "make examples       regenerate paper/generated, paper/results and paper/inputs in place"

all: build lean certificates paper planners coverage

build:
	cd solver && cmake --preset release && cmake --build --preset release -j $(JOBS)
	cd $(LEAN) && lake build zeno-check zeno-front

lean:
	cd $(LEAN) && lake build --wfail && lake env lean scripts/CheckAxioms.lean

certificates:
	$(PYTHON) tools/check_benchmark.py benchmark --zeno $(ZENO) --check $(CHECK) --workers $(JOBS)

paper:
	$(PYTHON) paper/scripts/gen_seed_variation.py --check
	$(FIGURE_PYTHON) paper/scripts/gen_examples.py --check --lean $(LEAN)
	$(FIGURE_PYTHON) paper/scripts/gen_transfer_figure.py --check
	$(FIGURE_PYTHON) paper/scripts/gen_front_recovery.py --check
	$(FIGURE_PYTHON) paper/scripts/gen_between_hubs.py --check
	$(FIGURE_PYTHON) paper/scripts/gen_map_families.py --check
	$(FIGURE_PYTHON) paper/scripts/gen_benchmark_figures.py --check
	$(PYTHON) paper/scripts/check_binding.py --check
	$(PYTHON) paper/scripts/gen_numbers.py --check

examples:
	$(PYTHON) paper/scripts/gen_seed_variation.py
	$(FIGURE_PYTHON) paper/scripts/gen_examples.py --lean $(LEAN)
	$(FIGURE_PYTHON) paper/scripts/gen_transfer_figure.py
	$(FIGURE_PYTHON) paper/scripts/gen_front_recovery.py
	$(FIGURE_PYTHON) paper/scripts/gen_between_hubs.py
	$(FIGURE_PYTHON) paper/scripts/gen_map_families.py
	$(FIGURE_PYTHON) paper/scripts/gen_benchmark_figures.py
	$(PYTHON) paper/scripts/check_binding.py --write
	$(PYTHON) paper/scripts/gen_numbers.py

numbers:
	$(PYTHON) paper/scripts/gen_seed_variation.py
	$(PYTHON) paper/scripts/gen_numbers.py

binding:
	$(PYTHON) paper/scripts/check_binding.py --write

planners:
	cd planners && bash verify_raw.sh ../solver
	$(PYTHON) planners/paper_numbers.py --out $(OUT)/S1
	cmp $(OUT)/S1/summary.json paper/results/S1_suite_eval/summary.json && echo "S1: identical"

coverage:
	$(PYTHON) construction/coverage_numbers.py --out $(OUT)/S3 --zeno $(ZENO) --check $(CHECK) --any-zeno --any-check

selection:
	mkdir -p $(OUT)
	c++ -std=c++17 -O2 -o $(OUT)/greedy tools/greedy.cpp
	cd construction && $(PYTHON) select_suite.py pool pool/grid.json selection --spec pool/spec.json \
	    --work ../$(OUT)/selection --zeno ../$(ZENO) --check ../$(CHECK) --greedy ../$(OUT)/greedy --jobs $(JOBS) --verify
	cd construction && $(PYTHON) select_cells.py pool/between-hubs-2nd pool/grid.json selection/between-hubs --verify

e14:
	ZS_E14_INSTANCES=$${ZS_E14_INSTANCES:-20} $(PYTHON) paper/experiments/E14_price_bound/run.py

website:
	ANON_SITE_URL=$(SITE_URL) ANON_REPO_URL=$(REPO_URL) ANON_COPY_ROOT=$(CURDIR) bash website/build-anon.sh docs
	$(PYTHON) website/companion/build.py

companion:
	$(PYTHON) website/companion/build.py
