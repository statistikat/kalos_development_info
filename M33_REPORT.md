# M33 milestone report — the rsa2c admission confirmed, and what "parity to the reference" means for a name that does not exist

M33 (30 November 2026) is a decision milestone with a two-line code footprint. The maintainer ruled on the rsa2/rsa2c question the m30 entry had gated behind the TD closure ("an rsa2/rsa2c admission decision should not precede its closure" — discharged at M31): **rsa2c stands admitted; `rsa2` is declined for the X-13 menu; the refusals gain a hint** ("take it").

## The ruling, in its reasoning

- **rsa2c: confirmed.** It has been operationally admitted for a week — in the template menu (`helpers.R`), the fixed-structure backend, the auto-admission suite (M25), diagnostics/dashboard surfaces (M6 era). The m30 re-measurement showed the profile at-or-better-than every recorded class (ll, AICc, a1, a6-a9, residuals, theta/beta-theta, AO coefficient, D18/D18a, i_f, cal BIT-EXACT; tables ≤3.638e-12; finals ≤6.82e-13; y_ef 1.030e-13) and the m31 fix corrected its TD columns to class-2. What was owed was the ruling, not code.
- **rsa2: declined, with the reason pinned.** The evidence inverts the intuition that refusing `rsa2` is a parity gap: the shared preset domain has no RSA2 spec — the JVM answers the name only through partial matching (`match.arg` wrapper, rjd3x13's gate, `X13Spec.fromString("rsa2")` reflection-proven `identical()` to `"rsa2c"`), and `sa_templates()$x13` never contained it on either side (m30). Aliasing it would invent a preset the reference format lacks; TRAMO/SEATS has the genuine `rsa2` and already exposes it through `perTramo()`.
- **The real residual gap, classified:** JDemetra+'s GUI "RSA2" menu item is metadata-built (`Meta2SaX13Auto.buildDefaultSpec`), not preset-built; serving that exact spec belongs to a raw-spec channel, an rsa4/rsa5c-class maintainer-discretion item, deferred.

## The code: hint, not alias

`template_rsa2_hint()` fires only for the exact pair (template = "rsa2", method = "x13") and is **appended after** both refusal messages — the generic `check_template` stop and the native ladder's final qualified-routes refusal — preserving every verbatim-pinned substring that older suites assert. The reference backend's own `match.arg` fold on the rjd3 path stays (it reproduces the reference), now disclosed by pin rather than by accident.

## Verification discipline

`test-rsa2-refusal.R`: 11 expectations, pre-registered (a +10 was corrected to +11 before execution when the fold-disclosure pin was added). The discrimination witness ran **both ways**: wired 11/0; baseline install (git-archive HEAD, same rkalos 9041, same file) fails exactly at the three hint expectations — and the witness immediately earned its keep by catching a first-draft pin that was **not discriminating** (matching bare `rsa2c` passes on baseline because the refusal already lists the menu; the pins now match the hint's own sentences). Full-suite wired-vs-baseline equivalence: **37 files / 3063 expectations / 0 fail** vs **37 / 3063 / 3** — the per-file movers diff is exactly the new file, every other row byte-equal across lanes. (The six pass-B bridge-roster files hard-stop the oracle capture-domain guard under the single-pass driver — by design, symmetric on both lanes, and none of them consumes either refusal message.)

## Why this milestone is worth its own file

It converts a "coverage gap" classification into a documented non-decision with proof: the family now states, in code and pin, that the X-13 menu's refusal of `rsa2` **is** the reference-faithful behavior — with the reference's accidental aliasing kept visible (disclosed fold pin) instead of quietly inherited. It also continues the hint-does-not-mean-alias principle the m30 entry argued: a helpful message is added exactly where it cannot change what fits.
