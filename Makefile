PY ?= python

.PHONY: install test synthetic phase4 analyze paper clean

install:
	$(PY) -m pip install -r requirements.txt

test:
	$(PY) -m pytest -q

# Synthetic study (CPU, ~1 h on 8 cores): tuning -> 30-seed Gate 1 -> interventions -> sweeps -> robustness
synthetic:
	$(PY) experiments/run_v2.py all
	$(PY) experiments/ortsae_grid_extension.py
	$(PY) experiments/robustness_v2.py
	$(PY) experiments/audit_r.py

# Phase 4 (Pythia-160M layer 8; downloads model + pile-10k, caches activations under phase4_cache/)
phase4:
	$(PY) phase4/prepare.py
	PYTHON=$(PY) bash phase4/pipeline.sh

# Rebuild every number, table, figure and the claim ledger from results/*.json
analyze:
	$(PY) scripts/analyze_v2.py
	$(PY) scripts/analyze_phase4.py
	$(PY) scripts/make_figures.py
	$(PY) scripts/make_phase4.py
	$(PY) scripts/make_numbers.py

paper: analyze
	cd paper && pdflatex -interaction=nonstopmode main && bibtex main && pdflatex -interaction=nonstopmode main && pdflatex -interaction=nonstopmode main

clean:
	rm -f paper/*.aux paper/*.blg paper/*.out paper/*.log
