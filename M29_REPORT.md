# M29 milestone report — master-vs-branch re-measurement of the rsa3 pair: absent surfaces close at their measured classes

M29 (29 November 2026) was a re-measurement, not a change: the reference product (persephone3 `origin/master` `6a8cd78`, JVM backend, bridge + default domains) re-posed against the native branch (`rkalos_backend` at `2df4319` + rkalos 0.1.0.9040, core `3d49bcd`) on the full rsa3 surface, and the result was classified into the recorded divergence classes. Landing commit `0ab2b37`; the classification rides the M12 entry as its dated 2026-11-29 re-measurement bullet.

## What moved: three formerly-absent surfaces became comparable — and matched

The M12 entry had recorded M-stats, y_ef and i_f as "JVM-side-only coverage gaps … not divergences but absent surfaces", filed as slices P4/P5. Between M13 and M15 they were published natively; M29 measured them master-vs-branch for the first time and recorded the closure: **i_f bit-identical** (the `3ff0…`/`+0.0` constant words), **y_ef worst 3.13e-13** (inside its ratified 1e-12 tier), and the **M-stat battery worst abs 5.16e-15 / worst rel 1.27e-14 at m10/m11**, with m3/m4 bit-exact and the grades equal. The m10/m11 rel band was recorded as a **NEW-SURFACE class, not a budget change** — the entry says so explicitly: the class-1 "≤ 1e-14 rel" wording predates the battery's publication, neither covers nor governs it, and no recorded budget was relaxed or extended.

## What did not move: everything previously recorded

Re-measurement found **no movement in any previously recorded field**: finals at their recorded ulp residue, preadjustment/residuals/calendar bit-exact, and the TD F-test behaving as the M12 class description says (domain-sensitive at fc12 on the JVM side alone, pinned where qualified). Full per-field tables lived in the lane report (`tmp_opencode/m29-rsa3check/`, purged with the campaign scratch on 2026-11-30; the class conclusions are ledger-resident).

## Why re-measure at all

Because branch divergence is measured, not assumed. The M12 divergence classes were written against the 9032-era backend; three backends later (SLICOT, D4, vbuf — each of which M12/M11/M27 flagged as a filter-touching change), the honest question was whether the recorded classes still describe reality. They did. The same harness, pointed at rsa1/RSA2c one slice later (M30), is what surfaced the TD F-test divergence there and set off the M31/M32 closure arc.
