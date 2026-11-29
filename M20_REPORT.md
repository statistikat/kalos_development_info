# M20 milestone report — the 21-I stage-3 decision package: everything the admission ruling would need

M20 (28 November 2026) did not change behavior. It made the stage-3 decision decidable: kalos `68333b9` lands the decision package `kalos/docs/item21-stage3-admission-package-2026-11-28.md` — a live admission-surface inventory, a native-vs-native landing divergence bound, and the priced refusal-ladder options for routing rsa4/rsa5c-style automatic X-13 requests through the wrapper. The maintainer read it and ruled "(c)" the same day — admit rsa4/rsa5c at the next rkalos — executed as M25 two commits later.

## What the package contains (and why each piece was needed)

- **Live admission-surface inventory.** Every consumer-visible surface the admission would move, enumerated from the running code (wrapper gates, refusal pins, envelope fields) — the M25 presence-pin table is generated from this inventory, which is why that round could pre-register its movers exactly.
- **Native-vs-native landing divergence bound** and the disclosed borderline cases, most importantly the air/rsa4 AO(1954-02): scan t = **−3.9014901208830359** vs cv = **3.8898377639404154** — a landing that differs between the native routes near the threshold, disclosed in §4 so the admission could not be judged on cherry-picked fits, and the reason rsa4/air was deliberately NOT JVM-pinned downstream while rsa5c/air was.
- **Priced refusal-ladder options** — each widening path with its implementation price and its honesty cost, so "(c)" was a choice between enumerated futures, not an open-ended approval. The easter flip margin 0.768981 (from M18) rode in as a replay-pinned constant.

## Why this shape

This is the campaign's standing pattern for maintainer decisions: the implementing side does not ask "may I widen the refusal?" in prose; it lands a dossier with measured margins and options, the ruling names an option, and the executing round (M25) inherits a pre-registered acceptance object. The package also fixed the interpretation of the stage-1/2 replays for the ruling (12/12 + 17/18 with the one miss proven easter-independent — M17/M18), so the ruling knew exactly which decision bits were byte-certified and which were disclosed exceptions.

## Follow-on slices before the admission could land

rkalos `4b0d9d7` (9038) amended the automatic envelope with the `td_clustering` pass-through while explicitly **holding the rsa4/rsa5c admission for slice 3** (M21), and pykalos `4f296cd` exposed the same pass-through admitting the rsa5c td7 shape (M22) — both certified byte-identical on every pre-existing route. With the envelope complete, the admission itself rode M23 (core prerequisite) and M25 (consumer).
