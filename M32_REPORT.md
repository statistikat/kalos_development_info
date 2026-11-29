# M32 milestone report — rkalos 9041: the downstream re-certification round

M32 (29–30 November 2026) is the rkalos-side re-certification lane (`m32-rkalos`) around the 0.1.0.9041 fix (`eb19829`): the round that turned "the fix is R-only and cannot move anything else" from an argument into measurements. Companion to M31 (attribution + fix + consumer); reported together in the p3 ledger's head entry and the rkalos commit record.

## What was re-certified, and how

1. **The frozen route suites.** The full rkalos tinytest battery re-ran with expectation counts PRE-REGISTERED before execution and met EXACTLY: **310616 / 310620** across the suite arms. No expectation count drifted anywhere outside the authorized td-parity files; the pre-registration meant any surprise movement would have been a stop, not a footnote.
2. **The fit matrix.** The 1517-check coefficient-maxima matrix (anchors 4.87286502e-07 / 8.96039670e-09 / 1.10276233e-11 / 9.89075488e-12) reproduced byte-identical — one sha across pre-fix (9040) and post-fix (9041) states. This matters because the fit matrix is the broadest surface the family owns: its byte-identity is the strongest available statement that a wrapper-level input-selection fix is exactly that, wrapper-level.
3. **capabilities().** Zero-bit drift — the advertise-bit precedent honored: consumers cannot observe 9041 except through the corrected numbers themselves.
4. **The td attach itself.** On the rkalos side the corrected attach is pinned as measured class-2 tuples against the live-recorded JVM words (the same 3.65e-08/1.45e-08/3.78e-09/2.68e-09 margins the consumer pins mirror at its own layer), plus the structural zero-delta witnesses: on calendar-free routes the raw-slice selection is provably identity (`d11 == finalSA`), pinned bit-for-bit, so the fix is certified both by measurement where it moves and by proof where it cannot.

## The 9041 state of the chain

With M32 the chain stood: kalos `3d49bcd` pushed; rkalos `eb19829` (9041) committed, awaiting the maintainer's push (the p3 `Remotes` pin `github::statistikat/rkalos@eb198290…` is GitHub-resolvable only after it — disclosed in the p3 ledger, never in DESCRIPTION, per the `fe3b049` rule); pykalos at `4f296cd` unaffected (the Python binding's surface carries no td F-test attach); p3 at `314f250` with DESCRIPTION floor `rkalos (>= 0.1.0.9041)`.

## Hosted-CI posture established this window (recorded here for continuity)

Step-level CI inspection across all four repos (public API): kalos red chronic and pre-existing (identical failing steps before and after the chain — root cause needs a maintainer-side log/token, still open); rkalos 9040 went ubuntu/macos green for the first time in history; the p3 Linux check + pkgdown failure was OUR `fe3b049`-class Remotes-comment bug and cleared with its fix. The kalos chronic-red root-cause remains the one open external dependency as this window closes.
