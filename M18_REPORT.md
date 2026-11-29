# M18 milestone report — 21-I stage 2: the Easter battery lands next to the ATD machine

M18 (28 November 2026) continued the staged calendar-detection plan: kalos `f038e0e` wires the EasterDetectionModule candidate comparator into the automatic driver and replays it bit-for-bit against the frozen JVM Easter battery; rkalos `13de47f` (9037) adopts the Easter pass-through at its pin table; pykalos `5395439` mirrors the re-pin. The refusal-ladder extension (stage 3) explicitly stayed a maintainer decision.

## The machine and its placement

`run_eas` implements the candidate comparator: request data `use_easter_detection`, candidate durations = the decoder's TEST_ADD/Auto list **{1, 8, 15}** (decoder offsets 334–351), estimation eps 1e-5. It fires at the two regAIC anchors beside the ATD step — **eas0 right after atd0**, one re-fire per round inside the same stable-and-loop≤1 skip guard — each firing comparing the easter-stripped baseline against every candidate duration **on the live td state**: landed td/lp columns and the LoP preadjustment ride through untouched, so the ATD arms carry an already-landed easter column in refiring rounds — the TD×Easter interplay of one refiring round, exactly as the JVM runs it. The `EasterDetectionModule.Info` payload (candidate names, baseline ll0, per-arm ll[]) is recorded as `AutoEasRecord`.

Selection correctness rides the extracted `kalos::jvm_aicc_select_best` seam — the AICcComparator array overload with its **exact bytecode semantics** (unconditional first-candidate accept, `dcmpg` NaN skips, strict gate against the baseline, ties keeping the earlier candidate) — shared by driver and pin test, so every pinned decision is derived from the pinned selection machine, not restated.

## Replay qualification

**17/18 EAS decision bits** against the double-captured JVM Easter battery (12 cells byte-identical modulo the timing line). The single miss — rsa5c/tdeff `round1.eas` — sits on the stage-1 refine/AMI ODM-boundary state and was **proven easter-independent**: the JVM round-1 ATD ssq is identical with and without the easter leg, and the native round-1 values are byte-equal to the frozen stage-1 replay. The flip case's margin (0.768981) was carried forward as a disclosed, replay-pinned constant into the M25 admission package (§4 disclosures) rather than swept.

## Position in the campaign

After M18 both calendar machines exist, replay-proven, dark by default. What remained was purely the ladder decision — which automatic templates may request them, with which wrapper-visible surface — priced next (M20) and ruled (M25).
