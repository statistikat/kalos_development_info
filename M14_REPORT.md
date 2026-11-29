# M14 milestone report — the X-11 diagnostic battery goes live on the native lanes

M14 (28 November 2026) put the X-11 monitoring-statistics battery on both native X-13 envelopes and consumed it end to end under the reference's own names. The rkalos re-pin `cf324c1` (v0.1.0.9034, core `c3706ea`) publishes `x11_mstats` — `status`, `m1..m11` through the pinned `getM` clamp, `q`, `qm2`, `q_grade`, `qm2_grade` — on the automatic (rsa3) and stock-estimated (RSA0/RSA1/RSA2c) routes. Ledger entry: persephone3 `IMPLEMENTATION_STATUS.md` "The X-11 diagnostic battery goes live…"; core publication in kalos `c3706ea` ("…m1..m11, q and qm2 replay twelve cases with the D9 default-table seam closed").

## Surface mapping by live read, not invention

The mapping target was the pre-existing name-based consumption of the REFERENCE battery (`mstats`/`q`/`qm2`, `m1..m11` in `diagnostic_rules.R`, `diagnosticsTable.R`, `printDiagnostics.R`), verified against a LIVE rjd3 `rsa3` run in the bridge domain. Decisions: the raw block keeps the rkalos field name verbatim (`output$x11_mstats`, envelope fields are never renamed); the result envelope mirrors it as `result$mstats` — the reference's user-visible name, both lanes; refused battery answers echo verbatim (`"unsupported:pseudo_additive"`, untouched `-1`/`NaN` words) and stay ABSENT where no battery exists (restricted/TRAMO lanes, rkalos < 9034); diagnostic columns Q/Q2 take native-first paths with the shared finite-value guard so an interpreted refusal never happens; `nMstatOutside` shares one formula; dashboard cards fill from the battery (previously honest NA). Honest gaps kept on the record both ways: the `m-statistics.*` canonical nodes remain reference-lane artifacts (no core counterpart), and the core's extra grade words have no reference equivalent; `TotalQ` stays honest NA natively.

## The parity table (live JVM vs native, same rsa3 call, bridge domain)

At the core's certified tiers: **m3 and m4 and the grade words BIT**; the twelve remaining members at the core's measured-worst tier 3.226e-13, with achieved per-member values recorded (m1 7.6e-17 … worst m10/m11 **5.163e-15** — 63× inside the pinned tier, nothing pinned looser than the certified value). Q/Q2 land as the JVM's own table values (0.26 / 0.29).

## Certification and roster discipline

`test-native-x11-mstats.R` joined the bridge-parity roster as its sixth file (live-recorded hex words on both lanes — no hand-set numerics; mirror/column/card consumption; absence arms; the PADD refuse-answer verbatim; same-call cross-backend parity). Trio on the 9034 backend: native **18 / 4516 / 0**, Pass A **40 / 6557 / 0**, Pass B **6 / 5844 / 0** — movement exactly the new file's rows, the five baseline pass-B tuples byte-identical, zero movers elsewhere. `capabilities()` byte-identical to the 9033-era recording (the advertise-bit precedent stands); `verify-nojava` PASS with the automatic block now showing Q 0.26 Q2 0.29 while the restricted row stays NA/NA honestly; lifecycle `STEPS=41 GAPS=0`. DESCRIPTION stayed at the 9032 floor by the standing push-dependency rule: an older rkalos simply carries no battery, and the absence arms serve.

## Why it mattered downstream

The battery became the measured backbone of every later master-vs-branch re-measurement: its per-member tiers (bit for m3/m4/m7-ish, ≤5.16e-15 abs / 1.27e-14 rel worst at m10/m11) are the class definitions the rsa3/rsa1/rsa2c re-measurements (M29/M30) compared against, and the Q/Q2 pair is what the dashboard and quality-report lanes consume.
