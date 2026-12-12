# CoDI: Which Decoder Pairs Should Be Orthogonal?

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Tests](https://img.shields.io/badge/tests-37%20passed-brightgreen.svg)](tests/)
![Python](https://img.shields.io/badge/python-3.10%2B-blue.svg)

Code, raw results and manuscript for **"Which Decoder Pairs Should Be Orthogonal? Co-Firing Pair Identity and Feature Absorption in Sparse Autoencoders"** (Adithya Kammati).

## Abstract

Feature absorption, in which a general sparse-autoencoder (SAE) latent fails to fire because a more specific latent has taken over its direction, undermines SAEs as interpretability tools. Decoder-orthogonality penalties (OrtSAE) and similarity-gated penalties (C²R) reduce absorption but act on many latent pairs at once. We split the uniform pairwise decoder-incoherence penalty exactly into a part weighted by how often two latents fire together (**CoDI**) and a complementary exclusive part (**ExDI**), and test causally which pairs matter on a superposition benchmark with ground-truth hierarchical features. Across 30 seeds, CoDI has lower absorption than five controls (gradient-norm-matched uniform and exclusive penalties, a shuffled-pair control, a frequency-only control), and mid-training interventions show it can reverse absorption that has already formed. **All of this evidence is synthetic.** A transfer test fixed before any test seed was run, on the layer-8 residual stream of Pythia-160M-deduped with SAEBench first-letter absorption (5 seeds), does **not** reproduce the result: CoDI's mean absorption is lower than BatchTopK's, but every paired 95% CI includes zero, so the pre-specified gate fails (details below).

## Main results

### Synthetic study, 30 test seeds (Gate 1)

BatchTopK SAEs, m = 128 latents, k = 5, ground-truth hierarchical features. Absorption with 95% bootstrap CI; Δ is CoDI minus the arm (paired bootstrap, negative favours CoDI).

| Arm | Absorption [95% CI] | Δ vs. CoDI [95% CI] | FVU | Dead | Partial (%) |
|---|---|---|---|---|---|
| BatchTopK (no penalty) | 0.217 [0.200, 0.235] | −0.169 [−0.186, −0.153] | 0.0653 | 0.057 | 76 |
| **CoDI** (w = r) | **0.047 [0.041, 0.055]** | — | 0.0703 | 0.107 | 31 |
| UniDI (w = 1) | 0.030 [0.025, 0.037] | +0.017 [+0.009, +0.024] | 0.1014 | 0.111 | 18 |
| ExDI (w = 1 − r) | 0.133 [0.114, 0.152] | −0.086 [−0.104, −0.068] | 0.1366 | 0.227 | 47 |
| UniDI, grad.-matched | 0.070 [0.061, 0.080] | −0.023 [−0.031, −0.016] | 0.0798 | 0.109 | 44 |
| ExDI, grad.-matched | 0.153 [0.130, 0.177] | −0.106 [−0.131, −0.082] | 0.1183 | 0.173 | 53 |
| Shuffled pairs | 0.125 [0.113, 0.139] | −0.078 [−0.089, −0.068] | 0.0736 | 0.095 | 61 |
| Shuffled pairs, grad.-matched | 0.126 [0.112, 0.140] | −0.079 [−0.090, −0.068] | 0.0739 | 0.087 | 60 |
| Frequency-only, grad.-matched | 0.092 [0.081, 0.103] | −0.045 [−0.054, −0.037] | 0.0784 | 0.128 | 46 |
| CoDI, r frozen at step 200 | 0.073 [0.064, 0.083] | −0.026 [−0.033, −0.019] | 0.0715 | 0.101 | 42 |
| OrtSAE (validation-tuned) | 0.064 [0.056, 0.071] | −0.016 [−0.023, −0.010] | 0.0784 | 0.062 | 43 |
| C²R (validation-tuned) | 0.067 [0.059, 0.075] | −0.020 [−0.026, −0.013] | 0.0751 | 0.050 | 45 |

* Against the five controls, CoDI has lower absorption and lower FVU (all Holm-adjusted p ≤ 5.7 × 10⁻⁷).
* Mid-training switch: turning CoDI on at step 1250 lowers absorption from 0.188 to 0.049, matching CoDI throughout; turning it off lets absorption rise from 0.048 to 0.179.
* **Costs and caveats:** CoDI leaves more dead latents (0.107) than OrtSAE (0.062), C²R (0.050) or BatchTopK (0.057); Matryoshka reaches lower absorption (0.021) at a higher FVU; uniform (non-gradient-matched) UniDI has lower absorption but much worse FVU. OrtSAE and C²R are re-implementations at m = 128, far below their published scale.

![Gate 1](paper/figures/fig1_gate1.png)
![Intervention dynamics](paper/figures/fig2_dynamics.png)
![Matching audit and Pareto front](paper/figures/fig3_matching_pareto.png)

### Real-LM transfer, Pythia-160M-deduped layer 8, 5 test seeds (Phase 4): negative result

Protocol: [`phase4/PROTOCOL.md`](phase4/PROTOCOL.md), written before any test seed was run. BatchTopK, m = 2048, k = 32, 1,600 steps on 1.65 M Pile tokens; SAEBench first-letter absorption over the 22 letters with probe F1 > 0.6 (8,229 prompts). Mean [95% bootstrap CI].

| Arm | λ | Absorption | FVU | CE recovered | Dead | CoDI lower | Holm p |
|---|---|---|---|---|---|---|---|
| BatchTopK | 0 | 0.047 [0.025, 0.070] | 0.0720 | 0.919 | 0.000 | 4/5 | 0.625 |
| **CoDI** | 530 | **0.033 [0.020, 0.047]** | 0.0819 | 0.903 | 0.016 | — | — |
| UniDI (matched) | 530 | 0.047 [0.036, 0.058] | 0.0852 | 0.897 | 0.005 | 3/5 | 1.000 |
| ExDI (matched) | 530 | 0.011 [0.003, 0.020] | 0.1270 | 0.570 | 0.331 | 0/5 | 0.250 |
| Shuffled pairs (grad.-matched) | 530 | 0.045 [0.033, 0.060] | 0.0857 | 0.890 | 0.004 | 3/5 | 1.000 |
| Frequency-only | 530 | 0.035 [0.027, 0.043] | 0.1078 | 0.802 | 0.390 | 3/5 | 1.000 |
| OrtSAE | 1200 | 0.058 [0.035, 0.084] | 0.0779 | 0.914 | 0.000 | 4/5 | 0.562 |
| C²R | 130 | 0.039 [0.025, 0.060] | 0.0779 | 0.908 | 0.006 | 4/5 | 0.625 |

**Gate 2 fails.** CoDI's mean absorption is below BatchTopK's, but the paired CI [−0.039, +0.011] includes zero, and CoDI also raises FVU (0.0720 → 0.0819). The same holds for the three intact controls. ExDI (matched) scores lowest on absorption only because the dictionary collapses (FVU 0.127, CE recovered 0.570, 33% dead latents, full-absorption rate 0.414), so a low mean absorption fraction is not by itself evidence of a better SAE. With n = 5 the smallest attainable two-sided Wilcoxon p is 0.0625, so the pre-registered gate rests on paired bootstrap CIs and seed consistency. The experiment is underpowered (5 seeds, 1,600 CPU steps, m = 2048, one small model); a GPU rerun with more seeds, wider dictionaries and a second model is the obvious next step.

![Pythia-160M transfer](paper/figures/fig_phase4_pythia.png)

## Repository layout

| Path | Contents |
|---|---|
| `src/` | Ground-truth data generator, SAE variants (ReLU-L1, TopK, BatchTopK, Matryoshka, UniDI, ExDI, CoDI, OrtSAE, C²R, controls), metrics, training loop |
| `experiments/` | Validation tuning, 30-seed Gate 1, interventions, sweeps, robustness, co-firing audit |
| `phase4/` | Pythia-160M pipeline: model wrapper, SAEBench port, preparation, calibration, runner, `PROTOCOL.md` |
| `audit/` | `phase1_audit.md` (equation/baseline audit) and vendored SAEBench reference sources |
| `scripts/` | Statistics, figure, table and claim-ledger generation (no number in the paper is typed by hand) |
| `results/` | Raw run files (`v2_*.json`, `phase4_*.json`) and logs; `legacy_v1/` is the superseded first run |
| `paper/` | NeurIPS-style LaTeX source, generated tables/figures, `main.pdf`, `claim_ledger.md`, `adversarial_review.md` |
| `tests/` | 37 unit tests |

## Quick start

```bash
python -m venv .venv && . .venv/bin/activate
pip install -r requirements.txt
make test          # 37 tests, ~5 s on CPU
```

### Reproduce

```bash
make synthetic     # tuning, 30-seed Gate 1, interventions, sweeps, robustness, audit (CPU, several hours on 8 cores)
make phase4        # Pythia-160M layer 8: caches activations, calibrates, tunes, runs 8 arms x 5 seeds (downloads model and pile-10k)
make analyze       # regenerate summaries, figures, tables, numbers.tex and claim_ledger.md from results/*.json
make paper         # rebuild paper/main.pdf (needs pdflatex and bibtex)
```

The tracked `results/` files are the exact raw runs behind every number in the paper, so `make analyze` and `make paper` work without rerunning any training. Every number in `paper/main.tex` maps to a raw-result field in [`paper/claim_ledger.md`](paper/claim_ledger.md).

## Honest limitations

* The causal evidence is synthetic (d = 64, 128 ground-truth features). The one language-model test is negative and underpowered.
* CoDI trades more dead latents for lower absorption in the synthetic study.
* Gradient-norm matching fixes the size of the decoder gradient, not its direction or Adam's per-parameter normalisation.
* OrtSAE and C²R are our re-implementations at small scale.

## Citation

```bibtex
@misc{kammati2026codi,
  title  = {Which Decoder Pairs Should Be Orthogonal? Co-Firing Pair Identity and Feature Absorption in Sparse Autoencoders},
  author = {Kammati, Adithya},
  year   = {2026},
  note   = {Preprint. Code: https://github.com/Adi-gitX/codi-sae-absorption},
}
```

## License

MIT. See [LICENSE](LICENSE). Copyright (c) 2026 Adithya Kammati. The files in `audit/saebench_ref/` are reference copies of SAEBench source kept for the audit, and remain under their original licence.
