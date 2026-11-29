# M19 milestone report — the pykalos chain rides the calendar stages

M19 (28 November 2026) is the downstream leg of the 21-I stages in the Python binding: pykalos re-pins its vendored core through the ATD and Easter advances and re-certifies every pre-existing route byte-identical — `ebaf983` (core at the stage-1 ATD machine, `ec3f3a6`: "adopting the narrowed refusal gate and certifying every pre-existing route byte-identical") and `5395439` (core at the stage-2 Easter battery, `f038e0e`, same verdict). Both re-pins land in the m19 lane with its venv probe: the python 3.12 environment confirmed the **capabilities surface stays deferred-marked** for the calendar requests — the ATD/Easter machines are dark by default, so the Python-visible status is exactly the rkalos-side one, verified by probe rather than assumed.

## Context: the batched chain this continues

The pykalos re-pin line through this window reads `c5bacf8` (M10 fixed-coefficient solver) → `82a204f` (M11 SLICOT seam) → `23bef33` (M12 post-pivot filter) → `cd41894` (adaptation review refresh) → `f4f4a01` (M13 batch: stale-likelihood fix + additive forecast-errors API) → `ebaf983` (M17 stage 1) → `5395439` (M18 stage 2) → `4f296cd` (M22 stage-3 slice 2). The M10–M13 legs carried the obligations each core milestone recorded (pykalos `test_estimation.py` budgets replayed from `pins.txt`; the one known M10 re-pin of the retired "fully free blocks" refusal; the M12 measured-drift rebaselining class — destinations ≤3.135e-08 on arming shapes, gapped and k = 0 fixtures byte-identical).

## The discipline this leg demonstrates

Each binding re-pin certifies the FULL frozen route set, not just the touched surface: "every pre-existing route byte-identical" is stated per commit, with the venv-probe witness that no advertise bit moved. The refusal-gate narrowing rode all three bindings (kalos core, rkalos table, pykalos validation) as one semantic change with three independent byte-witnesses.

*(Scope note: this report distills the pykalos-side evidence of the stage-1/2 window; the core-side qualification numbers are in M17/M18. Per-record ledger entries live in `pykalos` git history; the lane scratch (`m19-pykalos`) was purged with the other campaign scratch on 2026-11-30.)*
