# Adversarial review: "Which Decoder Pairs Should Be Orthogonal? Co-Firing Pair Identity Drives Absorption Reduction in SAEs"

Written 12 Dec 2026 against `paper/main.tex`, `results/v2_summary.json` (after the OrtSAE grid extension, robustness and audit runs) and `paper/claim_ledger.md`. Six simulated reviewers, each told to look for reasons to reject. Items marked **FIXED** were changed in `main.tex` and the paper was recompiled with 0 errors, 0 undefined references or citations, and no overfull boxes.

## R1: Statistics and causal inference (score 6/10, weak accept)
- Gate 1 is pre-registered, paired by seed and Holm-corrected over the five controls. The effects are large. CoDI minus UniDI-m = -0.023 [-0.031, -0.016], Holm p = 5.7e-7; CoDI minus shuffled-gm = -0.079 [-0.090, -0.068]; CoDI minus frequency-only = -0.045 [-0.054, -0.037]. CoDI wins in every case, so I accept the verdict.
- *Concern:* "statistically indistinguishable" in the reversal experiment (Δ = +0.0014 [-0.0022, +0.0051], p = 0.57) argues from a null result. The CI is tight (about ±0.005 on a 0.05 baseline), so the claim is acceptable, but the authors should call it practical equivalence and give an equivalence margin. *Not changed. Minor.*
- *Concern:* gradient-norm matching fixes the size of the decoder gradient, not its direction, and not Adam's per-parameter normalisation. The Limitations section already says this. Fine.

## R2: Baselines and fairness (score 5/10, borderline)
- **FIXED (genuine flaw).** After the pre-registered OrtSAE grid extension, OrtSAE's selected λ moved from 2.5 to 5.0 and its 30 test seeds were re-run. At λ = 5.0, CoDI's FVU is *lower* than OrtSAE's (Δ = -0.0080 [-0.0092, -0.0069]). The old text said "FVU equal to OrtSAE's", which was out of date. The abstract and §5.4 now say "lower FVU than both".
- **FIXED (genuine flaw).** Matryoshka reaches *lower* absorption (0.021) than CoDI (0.047), at a higher FVU (0.0887). The old text listed this without comment, so a reader could think CoDI is the best method overall. §5.4 now says plainly that CoDI is not the lowest-absorption method, and that the paper's claim is about which pairs an orthogonality penalty must act on.
- Dead latents (CoDI 0.107 vs OrtSAE 0.062, C²R 0.050, BatchTopK 0.057) are stated in bold, with a CI. Honest reporting.
- OrtSAE and C²R are re-implementations at m = 128, far below their published scale. The Limitations section says so.

## R3: Robustness and generality (score 4/10, weak reject on significance; accept on honesty)
- **FIXED (genuine flaw).** The old text said CoDI's advantage over both decisive controls "keeps its sign in every condition". In the P(c|p) = 0.6 condition, CoDI minus UniDI-m = 0.000 [-0.002, +0.001], so the CI includes zero. The text now says the shuffled-control result holds everywhere, while the magnitude-control gap disappears when children are rarer and baseline absorption is low (0.045).
- *(Superseded by R7.)* The causal study is synthetic (d = 64, N = m = 128). The real-model test has now been run (Phase 4, Pythia-160M) and failed its pre-registered gate; see R7. **This remains the main risk of rejection.**

## R4: Implementation audit (score 6/10)
- **FIXED (genuine flaw).** Appendix B said the EMA co-firing estimate r "agrees closely" with r computed on 10^5 samples. The new audit (`results/v2_audit.json`) gives Pearson 0.506 and MAE 0.032 over live pairs: moderate agreement, not close. The text now says "moderate", notes that it beats a single batch (0.273), and explains that the controls show the noisy estimate still carries the pair-identity signal.
- 25/25 unit tests pass. They cover the exact decomposition to 1e-12, stop-gradient behaviour, multiset preservation, grad-norm matching to 1e-4, and brute-force checks of the OrtSAE and C²R equations. Strong.

## R5: Related work and citations (score 6/10)
- I checked every arXiv ID against arxiv.org on 12 Dec 2026: OrtSAE 2509.22033, C²R 2606.30609 and Suvorikova et al. 2611.05655 all resolve, with matching titles. No phantom citations.
- *Suggestion:* add the recent work on hierarchical or nested SAE losses. Optional.

## R6: Presentation and formatting (score 7/10)
- The preprint uses the official `neurips_2025.sty` in `[preprint]` mode; the TMLR copy uses the official `tmlr.sty`. Final audit state (ADI-10/ADI-11): both PDFs are **12 pages** (main body pp. 1–9, references pp. 9–10, appendices pp. 11–12). The NeurIPS checklist and its copied guideline text were removed from the preprint (`checklist.tex` is kept in the repository only for a future NeurIPS submission). 0 LaTeX/BibTeX errors, 0 undefined references, 0 overfull boxes.
- **FIXED (ADI-11 polish).** Figures 1–4 regenerated from the same JSON results with publication-size fonts (9 pt labels, 8 pt ticks at the 5.5 in text width; Fig. 4 redrawn at text width instead of being scaled down from 7 in, legend moved below the panels), compact arm names (UniDI-m, ExDI-m, Shuffled-gm, Freq-only) and no overlapping text. Table 3 no longer prints a signed zero (`-0.000` → `0.000`; the generator now prints any value that rounds to zero unsigned). No number changed.
- **FIXED (novelty overlap, ADI-11).** §2 now states the C²R/CoDI distinction explicitly: C²R weights a nearest-neighbour pair by the *sum of per-latent* activation norms (large whenever either latent is active), CoDI weights every pair by the *joint* co-firing rate r_ij (non-zero only when both fire together).
- **FIXED.** The Fig. 2(a,c) legends overlapped the curves and the y-tick labels, the Fig. 3(a) x-labels collided, and the Fig. 3(b) legend covered data points. The figures were regenerated and checked at 130 dpi.
- **Anonymity (resolved for TMLR).** The arXiv preprint is intentionally non-anonymous (`[preprint]`, live GitHub URL on page 1). The double-blind TMLR copy (`tmlr_submission/`) shows "Anonymous authors" and contains no name, affiliation or repository URL in either the PDF or the LaTeX source. A double-blind NeurIPS submission would still need `\usepackage{neurips_2025}` without the `[preprint]` option.

## R7: Real-LM transfer, Phase 4 (added 12 Dec 2026 after the Pythia-160M run; score 4/10 for main track)
Checked against `results/phase4_pythia_summary.json`, `phase4/PROTOCOL.md` and §5.5 / Table 4 / Fig. 4.
- **Gate 2 = FAIL under the pre-registered rule.** CoDI absorption 0.033 vs BatchTopK 0.047; paired Δ = -0.014 [-0.039, +0.011] (4/5 seeds). Against UniDI-m, shuffled-gm and frequency-only, CoDI is lower only in the mean (3/5 seeds each, all CIs include 0, Holm p = 1). CoDI is *higher* than ExDI-m (Δ = +0.021 [+0.011, +0.032], 0/5).
- **Honest-reporting check: PASS.** Abstract, Introduction (contribution 5), §5.5, Limitations and Conclusion all state the failure with exact numbers; the title no longer says pair identity "drives" absorption reduction in general. No sentence claims transfer.
- *Concern (addressed in text):* ExDI-m's "win" is a degenerate dictionary (FVU 0.127, CE recovered 0.570, 33% dead, full absorption 0.414). The paper says so but still counts it against CoDI, as the rule requires. Good; a reviewer could ask for a pre-registered quality filter next time.
- *Concern (addressed):* the only favourable CI (vs OrtSAE, [-0.052, -0.001]) is borderline with Holm-Wilcoxon p = 0.562; the paper explicitly declines to treat it as evidence.
- *Concern (not fixable now):* the test is underpowered (5 seeds, 1,600 CPU steps, m = 2048). The paper says it neither confirms nor rules out transfer. A main-track reviewer will want 10+ seeds and realistic SAE budgets.
- CoDI pays a reconstruction cost on Pythia (FVU +0.0099 every seed, CE recovered -0.016) and loses to OrtSAE/C2R on FVU and CE; reported.

## Meta-review
The causal design is clean, pre-registered and honestly reported. After the fixes above, every number matches `v2_summary.json` through the claim ledger. Updated outlook after Phase 4: the pre-registered Pythia-160M test failed (CoDI not reliably below BatchTopK or any control; reconstruction cost), and the paper reports this faithfully. Main track (NeurIPS/ICML/ICLR) is unlikely as-is. Best fit: **TMLR** or a **mechanistic-interpretability workshop**, framed as a synthetic causal result plus an honest negative transfer. Reopening main-track chances needs a better-powered GPU replication (10-20+ seeds, longer training, wider dictionaries, a second model).
