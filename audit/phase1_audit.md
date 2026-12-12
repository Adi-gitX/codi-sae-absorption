# Phase 0/1 audit: code, equations, baselines

Date: 2026-12-12 (IST). Scope: src/saes.py, src/metrics.py, src/train.py and the legacy v1 results (moved to results/legacy_v1/).
Status: all items below are fixed or verified, and the test suite passes (25 tests, pytest tests).

## 1. Eq. 2, the co-firing ratio r_ij = C_ij / min(pi_i, pi_j)
| Check | Finding | Action / test |
|---|---|---|
| Zero-guard for the denominator | v1 used pmin.clamp_min(1e-6). A latent that never fires got r = C/1e-6 = 0, so the result was correct, but the guard relied on C being exactly 0. | Replaced with an explicit torch.where(pmin > eps, C/pmin, 0) (cofire_ratio). test_r_range_symmetry_and_zero_guard and test_cofire_ratio_all_zero check it. |
| Range / clipping | C_ij <= min(pi_i, pi_j) holds batch-wise for binary masks, and the EMA preserves it because both sides use the same weights. r is in [0,1] up to float error, and the clamp only absorbs rounding. | test_r_range_symmetry_and_zero_guard asserts C <= pmin + 1e-6 after the EMA. |
| Scale invariance | r depends only on binary firing masks, so it does not change if activations are rescaled. The penalty uses unit-normalised decoder rows, so it does not change if the decoder norm changes. | test_r_scale_invariant, test_penalty_scale_invariant_to_decoder_norm |
| Definition | Matches the paper on a single batch. | test_r_matches_definition_single_batch |
| Diagonal | r_ii = 1 for live latents. It is masked out of every penalty by the off-diagonal mask. | test_r_diagonal_is_one_for_live_latents, test_weights_stop_gradient_and_range |
| Masks used | Statistics use the training-time BatchTopK masks (batch-level selection), which are the masks the penalty sees during training. Documented in Sec. 3. | n/a |
| Penalty normalisation | Omega = (1/m) * sum over ordered pairs i != j, so each unordered pair is counted twice. This is a constant factor absorbed in lambda, and it is identical for every pairwise mode, so comparisons are unaffected. | Documented in the src/saes.py docstring |

## 2. EMA vs. batch co-activation
The EMA (decay 0.99, about 100 batches of 1024) is compared against r computed on 1e5 fresh samples for trained CoDI SAEs, seeds 0-2 (experiments/audit_r.py -> results/v2_audit.json). The EMA is closer to the large-sample estimate than a single training batch is (numbers are in Appendix B of the paper and in v2_audit.json). The EMA is therefore the right statistic: per-batch r is noisier for rare latents.

## 3. Exact decomposition UniDI = CoDI + ExDI
Verified in value and in gradient to 1e-12 in float64 (test_exact_decomposition_value_and_gradient). This holds because the weights are stop-gradient and r + (1 - r) = 1 elementwise on the off-diagonal.

## 4. Baseline fidelity
### OrtSAE (arXiv:2509.22033, Korznikov et al., 2025), Eq. 3-4, checked against the arXiv text
* v1 bug: the "OrthoUniform" baseline was a mean-squared-cosine over all pairs (our UniDI), not OrtSAE. The v1 paper acknowledged this but compared against it as "uniform orthogonality".
* Fix: an exact ortsae_penalty. Random partition into K(m) = ceil(m/8192) chunks (K = 1 at m = 128); for each latent, the square of the max **signed** cosine to the other latents in its chunk; mean within chunks, then mean over chunks; cosine denominator guarded by delta. Applied every step. The paper's every-5th-step variant with gamma x 5 is an efficiency device, so it is not used.
* Tests: test_ortsae_matches_eq4_bruteforce, test_ortsae_chunked_is_mean_over_chunks, test_ortsae_uses_signed_max_cos.
* Tuning: the v2 grid {0.01 ... 2.5} selected the top value, so the grid was extended to {5, 10, 25} with the same rule (experiments/ortsae_grid_extension.py). The paper reports both selections.

### C2R (arXiv:2606.30609, Jin et al., ICML 2026), Eq. 15-16, checked against the arXiv text
* L = (1/k) sum_i ReLU(cos(w_i, w_j*(i)))^2 (||Z_:,i||_2 + ||Z_:,j*||_2), where j* = argmax_{j != i} cos is the nearest decoder neighbour and k = dictionary size. Gradients flow through both rho^2 (the "orthogonality gradient") and ||Z|| (the "consistency gradient"), as in their Eq. 18.
* The v1 implementation matched Eq. 16, but its lambda grid was capped at 0.3, which was also the selected value, so C2R was possibly under-tuned. The v2 grid is {0.03 ... 10}. The selected value (0.3) is now interior, and larger values violate the FVU constraint.
* Chunking (C = 8192) and period T = 5 (their App. B) are efficiency approximations. At m = 128 there is a single chunk, and T = 1.
* Test: test_c2r_matches_eq16_bruteforce_and_gradients (value plus non-zero gradients to both W and Z).

## 5. Control fidelity (new in v2)
* Gradient-norm matching: the penalty is rescaled every step by ||grad Omega_CoDI|| / ||grad Omega_ctrl||, computed on the current model. test_gradient_norm_matching checks equality to 1e-4.
* Shuffled pairs: the upper-triangular entries of r are permuted every step with a separate seeded generator. The weight multiset is preserved exactly, and the matrix stays symmetric (test_shuffled_preserves_weight_multiset).
* Frequency-only: w = pi_i pi_j / min(pi_i, pi_j), the value of r under independent firing (test_freq_weights_formula).
* Frozen: r is frozen at the end of warm-up (test_frozen_r_does_not_track).

## 6. Metrics
* v1 matched features to latents by maximal decoder cosine only. This is not one-to-one: in most families a parent and one child share a matched latent (see Phase 6).
* Added: Hungarian one-to-one assignment (scipy linear_sum_assignment on cosine), activation-correlation matching, collision counts, and agreement rates (test_hungarian_is_one_to_one, test_oracle_decoder_matches_identity).

## 7. Statistics
* v1 used paired t-tests over 5 seeds. v2 uses 30 seeds, paired bootstrap CIs (10,000 resamples), two-sided Wilcoxon signed-rank tests, and a Holm correction over the 5 Gate-1 controls. The Gate-1 criterion was fixed in code (scripts/analyze_v2.py) before the test seeds were run.

## 8. Citations
All 17 bibliography entries were checked against the arXiv API (title, authors, year, ID) on 2026-12-12. C2R's "Accepted by ICML 2026" comes from its arXiv comment field. arXiv:2611.05655 ("When Are Two SAE Latents the Same Feature?", Suvorikova, Latypov, Trukhan, Dorn, 2026) exists and is cited only for the matching discussion.

## Note on the protocol document
The subagent could not open the attached protocol file (it is private to the parent agent). The phase structure and the Gate-1 decision rule used here are taken from the task brief. The rule is: Gate 1 passes only if CoDI beats every pair-identity and magnitude control with a 95% CI excluding 0 and Holm p < 0.05.
