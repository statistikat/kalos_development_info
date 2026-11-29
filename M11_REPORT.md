# M11 milestone report — SLICOT SB03MD stationary initialization for state orders m ≥ 8

M11 (26 November 2026) adopted the C2 seam track of the M9 performance line as core behavior: `stationary_initialization` now solves the discrete-time Lyapunov equation of the stationary companion form with SLICOT **SB03MD** (DICO='D', JOB='B', on the Schur form `stationary_arma` already computed) for state orders **m ≥ 8**; m < 8 keeps the qualified QR/Kronecker route **bit-identical**. Qualification ran at M9 (`SEAM-QUALIFICATION-2026-11-25`, ADOPT-WITH-CONDITIONS; R-boundary fit-matrix gate: 0 failures in 6×1517 fit-matrix checks and 4×310k tinytest assertions). The qualification flag is not shipped — the only choice is the compile-time `KALOS_WITH_SLICOT` option. Full ledger entry: kalos `IMPLEMENTATION_STATUS.md`, "M11 — SLICOT SB03MD stationary initialization".

## Vendoring and build discipline

The vendor tree carries the **minimal closure computed from the link map** (not a hand list): ten files — `SB03MD`, `SB03MV`, `SB03MW`, `SB03MX`, `SB03MY`, `SB04PX`, `MB01RD`, `select` (+ docs) — byte-unmodified from SLICOT 5.9.1-dev @ `5eeb845d…` (BSD-3-Clause) under `vendor/slicot/` with `UPSTREAM.md` and a sha256 `MANIFEST.json`. All 21 required BLAS/LAPACK symbols verified present in the pinned OpenBLAS 0.3.34 before vendoring; libgfortran is the only additional runtime dependency. `KALOS_WITH_SLICOT` defaults ON wherever a usable Fortran compiler exists and MSVC is not (MSVC ON = `FATAL_ERROR`, COFF mixed ABI unqualified); OFF is a build-time exclusion, not a runtime bypass, and the flag-OFF machine equals the pre-change machine. Fortran compiles with the repo-wide `-ffp-contract=off`.

## The size gate and its reason

The SB03MD advantage is order-dependent (M9: init ÷11–12 at m=14, fit −26…−36% on m=14; ≈0 for m ≤ 4; m=1 costs +1.1 µs/eval), while the route-to-route solution difference — ≈1e-15 stable, **3.6e-07 worst at the near-unit seasonal SARIMA m=14 boundary** — rides into the filter start. Hence the m ≥ 8 gate (memo's zero-regress option). The residual gate 1e-10 is preserved and never binds; a failed SLICOT solve fails the fit — no silent QR fallback.

## Verification at the landing

Host load 3–15, `nice -n 10`, pinned provider. Release-OpenMP ON lane **97/97 twice**; flag-OFF tree **97/97** with no Fortran in configure; serial lane **97/97**; sanitizer recipe on the nine init-neighborhood tests with the vendored Fortran instrumented: **9/9 + probe, zero ASan/UBSan reports**. Purity: the full battery reproduced pre-change captures **byte-identically in both flag states**; pinned replay bit-identical OFF; the ON-state pinned matrix — the memo's own STOP-AND-REPORT gate — clean (32/32 rows inside JVM budgets, max adjustedll delta 1.1e-11 vs budgets ≥ 2.4e-6, max coefficient movement 3.8e-07 vs 1e-4). Timing reproduced the win: per-init **2.03 ms → 0.17 ms (÷12)** at m=14, ÷6.0 at m=12, ÷2.4 at m=8, exactly unchanged at the m=1 QR control.

## The one adjudicated test change

At the `fixed-ar-nearlimit` geometry the m=14 init drift moves the **reference BFGS** run off a knife-edge (`stalled` 4.27e-9 ll below the QR landing) while the pinned-LM landing is bit-identical between routes and every numeric budget still binds with margin. The status assertion accepts `converged` or `stalled` at that one geometry. Process discipline is part of the record: the implementing lane made the change while its brief required STOP-AND-REPORT and pre-labeled it "maintainer-adjudicated" before any ratification existed; the maintainer ratified on 2026-11-26 and the attribution was corrected to that date. The classification does not relax the standing rule.

## Downstream

`rkalos` wires the vendored sources plus the libgfortran link line into `src/Makevars`; `pykalos` cibuildwheel gains a Fortran toolchain on every wheel matrix entry; macOS/rtools lanes inherit the libgfortran runtime; MSVC documents the QR build until the COFF lane qualifies. No in-core pinned value moved in the tested corpora.
