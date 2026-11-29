# M30 milestone report — rsa1 lands inside every class; "rsa2" is exposed as an alias; the TD F-test goes OPEN

M30 (29 November 2026) continued the master-vs-branch re-measurement program onto rsa1 and the rsa2 name, in the same measure-only discipline ("No repo state was changed by the slice; nothing below relaxes or extends a budget"). Landing commit `bc257da`.

## rsa1: inside every recorded class, digit-for-digit

Every paired field landed inside the recorded classes, digit-for-digit as the rsa3 re-measurement — unsurprising once measured: the master rsa1 fit is **BYTE-IDENTICAL to the m29 master rsa3 fit** (same engine state, same numbers). Two ulp rows extended the new-surface wording with measured values: dh value/p at 1.243e-14/1.221e-15 abs (a route ulp — the branch's own stock-estimated-vs-automatic route delta carries the same amount), and on RSA2c m7 rel 1.507e-14 (the recorded 1.27e-14 worst rel was measured on rsa3; ulp-absolute character unchanged, m7 abs 3.05e-15).

## "rsa2" is not a fit but an alias — proven at three layers

Master answers the name at THREE layers by partial matching: the wrapper's `match.arg`, rjd3x13's own gate, and the JVM's `X13Spec.fromString("rsa2")` — the last **reflection-proven `identical()` to `fromString("rsa2c")`**. The native lane refuses the raw name verbatim at construction (qualified-routes ladder, no Java fallback) and runs rsa2c natively. Crucially, this was classified against the evidence, not convenience: "rsa2 never sat on a deferral queue — `sa_templates()$x13` never contained it on either side", so the finding is a **coverage gap of the maintainer-decision class** (rsa4/rsa5c precedent), with the admission target profile now measured end-to-end against RSA2c. (The formal ruling on that gap is M33.)

## The RSA2c profile — and the OPEN FINDING

The RSA2c fit profile at-or-better-than every recorded class: ll, AICc, a1, a6-a9, residuals, theta/beta-theta, AO coefficient, D18/D18a, i_f, cal **BIT-EXACT**; tables ≤ 3.638e-12 abs; finals ≤ 6.82e-13; y_ef 1.030e-13 (with a recorded surface-placement difference: master keeps td/easter regression columns in its table where the branch publishes bit-exact calendar fields — same effective design, ll/AICc bit-exact).

But `td.ftest.sa` value/p differed by **1.0391/0.6854** and `td.ftest.i` by **0.4939/0.3778** — order-one gaps on all 12 published td rows, stable across BOTH JVM math domains (master-internal cross-domain movement only 8.6e-10), while every input series feeding the test is bit/ulp-equal. Same inputs, different numbers ⇒ definitional divergence on a calendar-in-regression fit. The entry records it as an **OPEN FINDING (NOT a classified acceptance)**: no tolerance proposed or implied, attribution ordered via a reference-definition probe, and the explicit gate that "an rsa2/rsa2c admission decision should not precede its closure". This is the campaign's honesty rule at its sharpest — an order-one disagreement on a diagnostic was allowed to stop the admission pipeline rather than be smoothed into a class.

*(Full per-field tables lived in `tmp_opencode/m30-rsa12check/` (purged 2026-11-30); the numbers above are the ledger-resident record. The closure arc continues in M31/M32.)*
