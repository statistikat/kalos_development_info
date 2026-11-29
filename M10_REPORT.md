# M10 milestone report — fixed coefficients on the pinned sum-of-squares solver (21-D.2 eligibility widening)

M10 (26 November 2026) landed the option-D lever of the M9 performance program as core behavior: the pinned sum-of-squares Levenberg–Marquardt route of `estimate_sarima_fixed` (`EstimationSolver::PinnedLevenbergMarquardt`) no longer requires fully free ARMA coefficient blocks. A request carrying per-entry `fixed` flags now runs the SAME qualified pinned machine over a reduced free-coordinate seam. The `KALOS_EXPERIMENT_LMBLOCK` qualification flag does not ship — the widened eligibility IS the behavior; clients still opt into the solver explicitly. Full ledger entry: kalos `IMPLEMENTATION_STATUS.md`, "M10 — Fixed coefficients on the pinned sum-of-squares solver".

## What shipped

The seam is a transcription of the mapping the pinned JVM itself builds whenever parameters are fixed (`RegArmaProcessor.compute` over `RegSarimaModel` → `SarimaFixedMapping`): `getDim` counts only free entries, touched coordinates are spliced into the pinned fixed clone, boundaries run the qualified `FilterUtility.checkRoots` per block, and validation stabilizes each block through the pinned `stabilize(..., 0.99)` / `fstabilize` pair, with the pinned `FunctionException` escape mapping onto the existing `SsqParamValidation::Invalid` damping tail. Landed as `detail::SsqFixedSeam`; the null-seam path is byte-identical to the pre-change machine. The landing contract is unchanged: fixed slots return bit-exact (signed zero included), `free_count == 0` keeps the pinned likelihood-only short circuit, status vocabulary untouched.

## Why it matters (measured)

On the pinned benchmark matrix: airline geometries go from 85–86 evaluations/fit to **11–12** (wall **2.4–3.4×**, matching the JVM's 10–17 band); mixed fixed-design geometries from 66–75 to 15–16 (wall **1.32–1.82×**) — the latter previously met the gate throw entirely on this route. All eight pinned replays stay inside budget (adjustedll 2e-8·(1+|pin|), coefficients 1e-4) with **zero decision flips**; landing agreement with the BFGS route holds within ≤7 hex-digit ulp on the surface adjusted-ll yardstick in every converged case. The 18-case adversarial probe widened 13 fixed-block LM records with 0 unexplained movements and 0 fixed-slot violations.

## Verification at the landing

Host load 6–12, every heavy step `nice -n 10`, pinned OpenBLAS provider. Release-OpenMP ctest **97/97 twice** (was 96 — `test_ssq_fixed_seam.cpp` added), serial lane **97/97**; CI sanitizer recipe on the eight estimation-neighborhood tests **8/8, zero ASan/UBSan reports** (556.19 s). Purity: the six estimation sweep tools reproduced pre-change captures **byte-identically** (27 / 4368 / 423 / 98 / 11 / 18 checks), twelve x11 corpus sweeps plus the 280-check x13 allocation sweep ran 0 failures, BFGS replay bit-identical on all eleven workloads. Manifest and migration gates green (209 core, 112 fixture, 416 evidence files; 406 historical verified).

## Follow-ups recorded (fixed later, or open by design)

- Stale `log_likelihood` on non-landing statuses (M9-H §7.2) — recorded here, **fixed at M13**.
- LM `start_not_evaluable` on fixed-design + JVM-order-fold geometries (M9-H §5) — recorded, unchanged class of geometry agrees across routes.
- HR-start combination (9–10 airline evaluations) stays an explicitly sequenced follow-up.
- SLICOT does not stack on this route (the pinned LM route never runs the diffuse stationary init) — M11's adoption targets the BFGS-keeping routes instead.

## Downstream

Every in-core `PinnedLevenbergMarquardt` consumer zero-fills its fixed masks, so all internal routes keep the null-seam path byte-for-byte. `rkalos` re-vendoring expected zero pinned movement; `pykalos` carried exactly one known re-pin (`test_fixed_coordinate_and_refusals` expecting the retired "fully free blocks" refusal), which became a landing-budget assertion at re-certification.
