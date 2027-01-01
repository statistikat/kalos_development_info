# Replaying the Eurostat comparisons

The [monthly](monthly/manifest.csv) and [quarterly](quarterly/manifest.csv) manifests record the Eurostat dissemination API queries, units, series definitions and source filenames. The seven frozen JSON-stat responses cover January 2011 to December 2025 or 2011 Q1 to 2025 Q4. The panel includes 27 EU countries. The independent replays read the files in this checkout because live Eurostat values can be revised.

The [six national calendar regressors](quarterly-td/rsa5c/country-td/regressors.csv) use observed national public holidays from Python Holidays 0.110 for Czechia, Germany, Croatia, Italy, Malta and Romania. A public holiday counts as Sunday. The Monday through Saturday counts minus Sunday are centered by quarter of year over 2000–2023. The holiday-free controls apply the same centering to ordinary dates. The regressors span 2000–2035 to cover backcasts and forecasts. These are experimental national calendars.

## Running the checks

From this directory, the first two commands use only a SHA-256 utility and base R. CI runs both. On Linux use `sha256sum --check SHA256SUMS` for the first command.

```sh
shasum -a 256 -c SHA256SUMS
Rscript --vanilla check-verifiers.R
```

Install rkalos and Persephone3 from their respective `main` and `rkalos_backend` branches, plus jsonlite, rjd3toolkit and rjd3x13 with a working Java runtime. Use `R_LIBS` to select an installed build. The current comparisons were checked with R 4.6.2, Kalos `aacaffd` via rkalos `5ab9e2e`, Persephone3 `4f8dc0f` and JDemetra+ 3.9 and 3.10.

```sh
Rscript --vanilla verify.R
Rscript --vanilla quarterly-td/rsa5c/verify.R
Rscript --vanilla quarterly-td/rsa5c/automatic/verify.R
Rscript --vanilla quarterly-td/rsa5c/country-td/verify.R
```

- The [panel verifier](verify.R) checks all 21,060 observation values and flags, 81 monthly cases, 53 fallback attempts and 32 endpoint records. It also runs the quarterly policy checks.
- [Quarterly replay](quarterly-td/rerun.R) checks 108 cases twice. First it disables fallback to recover the archived diagnostics. Then it tests the current policy, ten RSA5c trials, six endpoint refits and the selected Finnish investment fit. [verify-reference.R](quarterly-td/verify-reference.R) runs this replay and summarizes the 156 native and Java tests on the same D11 and D13 components. For the original RSA4 diagnostics a difference up to 2 × 10⁻⁸ in p is allowed, with the 5% decision held exact. One small difference even on OpenBLAS came from an [earlier near-unit moving-average forecast correction](https://github.com/statistikat/kalos/commit/5802ef11a915d70d8f82247ef2854f7678350189).
- The [direct RSA5c replay](quarterly-td/rsa5c/verify.R) checks all 30 fits and 20 endpoint comparisons. The [automatic replay](quarterly-td/rsa5c/automatic/verify.R) checks which alternatives were actually attempted and returned. Both apply the [same provider-aware comparison](quarterly-td/rsa5c/automatic/p-value.R) to archived RSA5c F statistics and p-values. Decisions and review reasons must agree exactly.
- The [national-calendar experiment](quarterly-td/rsa5c/country-td/verify.R) forces all six weekday regressors. Its 13 current-policy fits, two additional Malta probes and 19 holiday-free controls use Java to verify the residual trading-day test on the same working component. Each of the 15 national-calendar fits is also compared with an independent JDemetra+ fit. The model orders, transformation, mean, outlier labels, review reasons, 5% decisions and growth signs must match. The full fits can produce slightly different numerical inputs for the trading-day test.

The checks leave the archive unchanged. Add `--output=DIR` to the panel, quarterly, automatic or national-calendar replay to export fresh evidence to a separate directory.

## National-calendar history

The [archived trials](quarterly-td/rsa5c/country-td/fits.csv) and [decisions](quarterly-td/rsa5c/country-td/decisions.csv) predate [joint RegARIMA estimation](https://github.com/statistikat/rkalos/commit/dc4218e26edd9362353afdb96444883909d5f89f). To reproduce those numerical values, select the earlier engine in an isolated R library and run the following command. The historical replay was checked on R 4.5.2 with OpenBLAS, Kalos `733b435` and the earlier rkalos fitting route `automatic_spec_x13_fit_only`.

```sh
Rscript --vanilla quarterly-td/rsa5c/country-td/verify.R --historical
```

That mode checks the 15 original country fits against the frozen numbers and evaluates 17 controls. In the current mode, Maltese household consumption fails the full-sample residual trading-day test after switching to logs. Only the two extra probes fit its earlier endpoints. Croatian GDP fails the Ljung–Box check in 2025 Q2 after the AR(1) term drops out and the outlier specification changes. Only Czech GDP and Romanian fixed investment now pass the full sample and both endpoints with all six terms forced. Automatic calendar selection is a separate experiment.
