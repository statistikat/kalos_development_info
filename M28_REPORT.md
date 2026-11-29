# M28 milestone report — the TRAMO lane learns to echo: the M12 asymmetry retires as native presence

M28 (29 November 2026) is the persephone3 consumer of rkalos 9040's TRAMO effective-horizon echo pair: the M12-era ledger sentence "the TRAMO-SEATS [backend] echoes nothing" retires **for the native lane**, and every native TRAMO-path result now states its horizons. Landing commit `2df4319`; ledger entry "The TRAMO lane learns to echo…".

## What was enumerated before anything was edited

Live enumeration at `89ef994` found the asymmetry recorded in exactly the places a re-grounding, not an invention, could fix: the ledger M12 sentence and NEWS M12 bullet (both KEPT verbatim under dated closure brackets), `R/result_schema.R`'s comment (sentence kept + dated RETIRED bracket), and the test surface. A live JVM probe re-grounded the other half: **the JVM TRAMO lane publishes no effective-horizon echo** — so the rjd3 envelope keeps the pair honestly absent, and the retirement moved the native lane toward truth without dragging the reference lane along.

## The presence pins

`normalize_native_tramo_result()` passes the backend's echo list through verbatim (no recomputation, no hand-types): per-case pass-through identity to the backend list; defaults echo **0L/24L** (hex `00000000`/`00000018`) on all four templates; the zero-forecast/backcast-3 arm echoes **3L/0L** with `forecasts` NULL; the override arm 3/−1 echoes **3L/12L** (hex `00000003`/`0000000c`). New arms: `test-native-tramoseats.R` +13, per-template files +1/+12/+20/+29 combined-list assertions, `test-backend.R` rjd3 TRAMO arm now pins BOTH names NULL (the +1 lands twice — the parity loop iterates freq ∈ {12, 4} — a pre-registration correction disclosed and recorded at the measured value). The 0/0 error rows on the supplied-model bridge route are pinned upstream in rkalos `test-native-tramo-horizon-echo.R` — the consumer does not re-pin upstream contracts.

## Certification

Trio on the 9040 backend (harness copied VERBATIM from the m26 lane, sha-matched): native **20 / 4718 / 0**, pass A **42 / 6783 / 0**, pass B **6 / 5914 / 0**. The movers audit moved ZERO non-mover counts across the 9039→9040 backend swap — itself the downstream witness of the vbuf byte-identity (M24/M27). `verify-nojava` transcripts BYTE-IDENTICAL base→final (the tool has no echo pin), lifecycle STEPS=41 GAPS=0. The docs pair (roxygen + hand-synced Rd) documents the provenance, honoring the recorded roxygen-host-crash workaround.

## Why this small slice mattered

It completed the "result objects state what ran" contract family-wide: X-13 lanes echoed since M12, TRAMO lanes from here — closing the last documented asymmetry between what the kernels computed and what the envelopes published, with the JVM-side absence re-verified rather than assumed.
