# M17 milestone report — 21-I stage 1: the ATD trading-day machine enters the automatic driver

M17 (28 November 2026) started the calendar-detection campaign (roadmap item 21-I, the refusal of calendar/user-variable machinery in the automatic X-13 driver) with a decision dossier and staged probe-spec option (iv): batteries land first, the refusal-ladder extension stays a maintainer decision. Commits: kalos `2306b1e` (calendar-detection probe dossier with measured margins and options) → `ec3f3a6` (stage 1); downstream rkalos `be99468`/`7371ec9` (9036: zero-movement re-certification on core `ec3f3a6`, then the narrowed refusal gate) and pykalos `ebaf983` (same re-pin, byte-identical).

## The machine, mirrored at pinned anchors

`run_atd` in `src/x13_automatic.cpp` is the two-arm `AutomaticTradingRegressionModule` comparator (request data `automatic_trading_days`, `td_clustering` 0 = td2 … 8 = td7, leap-year, auto-adjust, aicc-diff, estimation eps), fired at the pinned calc anchors — **atd0 between the regAIC no-op and checkMu(1.96)**, one re-fire per round after the refine/AMI-removal block, skipped exactly when the round is stable with loop ≤ 1 (JVM calc 405–423). The JVM `Info` payload (per-arm observations/parameters/SsqErr/AICC on the Jacobian-adjusted likelihood, winner index) is recorded on the chain as `AutoAtdRecord`. The preadjust-vs-column fork follows the battery: a td win with auto-adjust sets the LoP preadjustment (JVM `lopTransform = LeapYear` iff auto_calendar->preadjusted), otherwise the td block lands as regression columns ahead of the outlier columns; a later RegressionVariablesTest removal can demote the preadjustment (21-G semantics). The refusal gate narrowed honestly: calendar/easter/user flags still refuse verbatim (string unchanged, pin updated); only `automatic_trading_days` runs the machine.

## Replay qualification

Bit-for-bit against the **frozen JVM TD-only battery** (double-captured, independently cross-checked): ATD decision bits **12/12**. The stage-1 zero-movement regression, the load-bracketed cost/determinism lane, the javap decode set and the generated tables ride with the slice.

## Three latent caller bugs, root-caused

The stage surfaced three pre-existing decoder/driver bugs that RSA2c-only replays could never see — including the log-level test being calendar-unaware (the decoder must hand `Builder.preadjust = autoAdjust ? lp : None`, making the 21-B unit calendar-aware at ATD-on states). All three were root-caused and fixed inside the slice, not papered over by the replay.

## Downstream

rkalos/pykalos re-pins certified **every pre-existing route byte-identical** (the ATD machine stays dark until a request sets the flag), and the narrowed refusal gate is the exact surface the later admission (M25) widened nothing beyond.
