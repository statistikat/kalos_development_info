# M16 milestone report — item 30 adopted: witness-gated structure-aware k = 0 steps

M16 (28 November 2026) opened and closed roadmap item 30 (k = 0 stationary-factorization routing) in one day, landing the maintainer's ruling "yes go with option (ii)". Commits: kalos `64c5804` (routing probe, measured options, frozen corpus) → `4b06d78` (adoption); dossier `kalos/docs/item30-k0-routing-probe-2026-11-28.md`.

## What adopted

In `src/diffuse_state_space.cpp`, k = 0 SARIMA-innovation steps become structure-aware: the observation/Joseph/predict-add folds skip the provably-zero terms of the generic ascending-k accumulators, starting from a +0-accumulator start (closing the sign-of-zero hazard) and writing through persistent `StructuralScratch` buffers. Routing is fail-closed behind a per-call shape witness: gate armed only by `sarima_innovations` at k == 0, requiring the armed factor, rank-zero initial basis, h = 0, `witness_e1_loading(Z)` and `witness_companion_columns(T)`. Scope per the ruling is a hard boundary: **the pointer-local idiom and exact-zero skips do not widen beyond k = 0**; every k > 0 and generic-diffuse route keeps its dense/factorized code. Deviations from the probe skeleton (in-place posterior/loading writes instead of return-and-copy, accumulator-semantics pz write) are value-identical and commented at the code; counter-instrumented builds confirm routing (sandwich = 0, joseph = 0; the per-step generic remainder is exactly the transition·state advance).

## The acceptance object: a 46 883-line byte oracle

`validation/evidence/native/k0-structural-goldens/` carries the frozen 24-arm panel captured at `64c5804` — both frozen k = 0 shapes, thirteen non-k0 controls, gapped / mean≠0 / near-boundary / zero-horizon arms, four refusal-THROW arms — with drivers, capture recipe, README and SHA256SUMS. The 101st CTest (`test_diffuse_k0_goldens.cpp`) replays it line-for-line: **24/24 arms BYTE-IDENTICAL over 46 857 compared lines**; capture-vs-replay `cmp` clean; negative controls fire (a one-ulp panel edit is caught); the HEAD library passes the same panel.

## Result and verification

Corpus-worst JVM evaluation ratio drops to **4.2×**. Verification: Release-OpenMP and serial ctest **101/101** each, ASan/UBSan diffuse-neighborhood subset clean, and the decision batteries reproduced with zero diff — the adoption moved no decision anywhere outside its own routing scope.

## Why the discipline mattered

Item 30 began as a probe (option register with measured ratios), the ruling named an option, and the landing was certified against an oracle captured BEFORE the adoption existed — the byte-identity acceptance object was frozen at the probe commit, so the adoption could not quietly redefine its own target. This became the template for later adoption slices (M27's replay-matrix certification works the same way).
