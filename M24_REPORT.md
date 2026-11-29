# M24 milestone report — rkalos 9040: the corrupted merge repaired, the echo pair exposed, vbuf certified downstream

M24 (29 November 2026) is the rkalos chain leg: `15387d4` pulled the GitHub main, `f12159e` repaired the damage it revealed, and `5487ca1` (0.1.0.9040) re-pinned the core to `3d49bcd` — the vbuf merge (M27 on the core side) — exposing the **TRAMO effective-horizon echo pair** at the R bridge and certifying the vbuf adoption at downstream byte-identity.

## The merge-corruption repair, stated plainly

`be99468` had been merged (`15387d4`) **with unresolved conflict markers committed into nine files** — DESCRIPTION, both core locks, `revision.hpp`, `CMakeLists`, the x13_automatic units, the CI workflow and the calendar-detection README. `f12159e` resolved the merge in favour of the certified 9039 chain with the supersession PROVEN, not assumed: every byte of the `be99468` side is contained in `7371ec9..41e8514`, so the merge tree was restored to the certified `41e8514` tree VERBATIM. The commit message records the corrupted-file inventory so the incident is auditable from git alone. (This is also why hosted CI showed a chronic red window on rkalos unrelated to any product change.)

## The echo pair at the bridge

9040 delivers what the M12 lane had recorded as asymmetric ("TRAMO-SEATS echoes nothing"): every TRAMO-path fit's envelope now carries `effective_backcast`/`effective_forecast` — the kernel's own month counts — with the zero-forecast/backcast arms pinned upstream in `test-native-tramo-horizon-echo.R`. The consumer retirement ("the M12 asymmetry retires") executed at M28.

## The vbuf downstream certification

9040 is also where the core-side vbuf adoption (M27) meets the frozen route sets: every pinned route re-measured **byte-identical** against the 9039-era golds — one sha difference and nothing else. Combined with the core's oracle replay and the pykalos witness, this completed the three-consumer byte-identity witness set for vbuf (fit-matrix-class byte-identity at the R boundary being the strictest of the three).

## Notes

The rkalos re-pin line of this window: 9039 `41e8514` → (GitHub merge `15387d4`, repair `f12159e`) → 9040 `5487ca1`. The DESCRIPTION `Remotes` pins of downstream packages resolved against GitHub only after the maintainer's push; the chain's ls-remote witnesses live in the consumer entries (M26/M28).
