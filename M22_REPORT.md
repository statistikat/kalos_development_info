# M22 milestone report — pykalos stage-3 slice 2: the td7 shape crosses the Python boundary

M22 (28 November 2026): pykalos `4f296cd` — "Expose the td_clustering pass-through at the automatic-fit boundary, admitting the rsa5c td7 shape (21-I stage 3 slice 2) with the default route certified byte-identical". The Python binding reaches the same envelope state rkalos reached at 9038 (M21): the automatic-fit request surface carries `td_clustering`, so the clustering scheme an admitted template would use is expressible and certifiable BEFORE the template itself is admitted — with the default route (td_clustering unset, automatic rsa3 semantics) certified byte-identical to the pre-change pins.

## What the td7 witness proves

The rsa5c template's ATD machine clusters weekdays under TD7; exercising that shape through the Python boundary before admission proves the plumbing (request validation, envelope round-trip, capability advertisement) carries the clustering ordinal without silently normalizing it to the rsa4 default. The corresponding consumer-side witness on the R side (regression-test tstats length 5 vs 8 for td2 vs td7 flowing end to end) lands at M25; the Python-side proof is that the boundary neither drops nor rewrites the value.

## Chain position

With M19 (stage 1/2 re-pins) and M22 (slice-2 pass-through), all three products — kalos core, rkalos 9038, pykalos — entered the admission ruling with the envelope complete and every frozen route byte-identical. This is why the M25 consumer round could be executed as pure pin retirement with a zero-envelope diff. The pykalos capability probe in the same window confirmed the advertised surface stayed deferred-marked for calendar requests that remain refused (the 21-I deferral list for calendar/user variables stays intact — only trading-day and Easter machinery was staged).

*(Scope note: distilled from the pykalos commit record and the admission package's Python-surface section (`kalos/docs/item21-stage3-admission-package-2026-11-28.md`); the m22 lane scratch (`m22-pykalos`/`m22-rkalos`, capability tables and per-route logs) was purged with the campaign scratch on 2026-11-30.)*
