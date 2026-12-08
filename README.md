# FlexD ISAC – Reproduction of Figs. 2–5

MATLAB reproduction of the numerical results of

> T. Perera, S. Atapattu, C. Weeraddana, J. Evans,
> "Opportunistic Beamforming and Dynamic Scheduling for Multi-User MIMO-ISAC Systems,"
> IEEE VTC2025-Spring.

| Figure | Sum rate vs. | Fixed parameters |
|---|---|---|
| Fig. 2 | max BS power (25–50 dBm) | P_max^(k) = 30 dBm, K = 3, 4, 5 |
| Fig. 3 | max user power (20–40 dBm) | P_max^(BS) = 40 dBm, K = 3, 4, 5 |
| Fig. 4 | radar SCNR threshold (4–20 dB) | K = 3, 4, 5 |
| Fig. 5 | number of users (2–8) | P_max^(BS) = 35 and 40 dBm |

Each figure compares **FlexD** (Algorithm 1 with pattern search over the UL/DL split), the **HD** baseline and the **ZF** baseline.

## How to run

1. Open MATLAB (base MATLAB only, no toolboxes needed).
2. Run `FlexD_ISAC_AllFigures.m` as a script.

Results are saved to `results_all_figures.mat` after every point and the run resumes from that file; delete it to recompute everything. The figures are exported as `fig2_…png` to `fig5_…png`.

Simulation size is set by `nMC` (channel realisations per point, default 200).

## Assumptions

Values not stated in the paper are marked `[assumed]` in the code (e.g. SCNR threshold for Figs. 2, 3, 5, carrier frequency, noise power, target/clutter distances, number of streams, Δ, stopping rules, HD/ZF baseline details). Places where the printed equations could not be used literally are marked `[note]`.
