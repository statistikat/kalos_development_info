# M23 milestone report — the stage-3 prerequisite at the core: y_ef on the landed calendar, and the TrendConstant correction

M23 (29 November 2026): kalos `27db83f` lands the 21-I stage-3 prerequisite — the M13-P5 forecast-standard-errors attach rebuilt to consume the LANDED automatic calendar — and corrects the TrendConstant column construction to the sparse `UnitRoots.D` reading. rkalos `41e8514` (0.1.0.9039) re-pins to it and retires the 9038-disclosed surface invariant, certifying every frozen route byte-identical.

## Defect 1: the attach ignored the landed calendar

The 9038 invariant (M21): an ATD-on request with a landed td variable and a forecast horizon answered `invalid X-13 automatic regression surface`, because `x13_automatic_forecast_errors` rebuilt the regression surface without the 21-I landed-calendar columns. The fix carries the column-generation parameters (td_clustering, td_lp_column, easter_duration) on `AutoCalendarLanding` and regenerates the landed td/lp/easter columns over the FORECAST-EXTENDED domain through the same pinned `calendar_generation` mirrors the landing estimation ran on — matching `RegSarimaModel.internalForecasts` (bytecode offsets 118–124: `regressionMatrix(domain.extend(0, h))`, the calendar variables computing their own future rows). The LoP preadjust arm carries its leap factors INSIDE the response before the log, mirroring `regY()` (offsets 183–279): the preadjusted effect enters the forecasts only, never the standard errors. **No fallback, no degraded-surface substitution** — the entry consumes exactly the final landed surface the estimation produced.

## Defect 2: the binomial trend constant

The pairing surfaced a second, independent defect in the same entry: `trend_constant_column` built the mean-correction column from the BINOMIAL expansion, where the JVM reads the sparse `UnitRoots.D` entries — equal on every shape the frozen routes exercise, divergent on dense-d seasonal geometries. Corrected to the sparse reading; the correction is invisible to the frozen panel (which is why it had survived) and is exactly the class the pairing-against-JVM method exists to catch.

## Downstream

`41e8514`: attach retired with the disclosed invariant gone, every frozen route byte-identical; the p3 DESCRIPTION Remotes pin moved to `41e8514` — and the M26 round's `git merge-base --is-ancestor 41e8514 f12159e` TRUE witness marked the maintainer push DISCHARGING the last push-dependency the m25 entry had disclosed. With the calendar attach landed and correct, the stage-3 admission (M25, ruled at M20) had no core preconditions left.
