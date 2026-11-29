# M21 milestone report — rkalos 9037/9038: the calendar stages reach the R boundary

M21 (28 November 2026) is the rkalos leg of the calendar-detection staging: `13de47f` (0.1.0.9037) re-pins the core to `f038e0e` and adopts the **stage-2 Easter pass-through at the pin table**; `4b0d9d7` (0.1.0.9038) amends the automatic envelope with the **`td_clustering` pass-through** and explicitly **holds the rsa4/rsa5c admission for slice 3**. Both commits certify **every pre-existing route byte-identical**; the 9037-era re-certification (serial and OpenMP log panels, compared against the pre-change logs) ran in the m21 lane with the explicit scope note that the fit matrix is NOT re-qualified for a pass-through that cannot move it — the frozen route set is, and it moved nothing.

## The envelope semantics

`td_clustering` is the request-visible knob selecting the ATD clustering scheme (0 = td2 for rsa4-style templates, 8 = td7 for rsa5c-style). Passing it through at the envelope — while the refusal ladder still holds rsa4/rsa5c — means the downstream wrappers could build and certify their admission machinery against the real envelope shape before the admission ruling executed, and the 9037 easter-passthrough likewise made `easter` request-visible (TEST_ADD semantics) without enabling anything by default. The version chain across the staging: 9036 (`be99468`/`7371ec9`, stage-1 zero movement + narrowed gate) → 9037 (Easter table) → 9038 (td_clustering) → 9039 (`41e8514`, M23).

## The disclosed invariant that set up M23

9038 disclosed a **surface invariant**: an ATD-on request with a landed td variable and a nonzero forecast horizon answered `invalid X-13 automatic regression surface` — the core's `x13_automatic_forecast_errors` rebuild ignored the landed-calendar columns. Rather than paper over it at the boundary, the invariant was recorded at the pin table as a disclosed item and settled at the core: `27db83f` rebuilt the attach on the landed calendar (M23), and `41e8514` "retire[d] the 9038-disclosed y_ef surface invariant with the landed-calendar attach" with every frozen route byte-identical. A disclosure that forces a core fix instead of a wrapper workaround is the pattern the ledger calls capability honesty; M21 is its cleanest instance.

## Why M21 exists as its own milestone

The staging meant the M25 admission contained ZERO envelope work: gates, decode keys, fingerprinting and the td2-vs-td7 witness all landed against 9038 semantics before the ruling executed, so the consumer round was pure presence. The 9039-era contract-drift enumeration at M25 confirmed the staging moved no wrapper pins (the only "deferred" strings still true were the refusal field name and the verbatim 21-I core status).
