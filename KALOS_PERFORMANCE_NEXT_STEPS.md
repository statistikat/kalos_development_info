# Kalos performance follow-up

The comparison build is Kalos `093847a` plus the fit-local QR and Kalman whitening workspace change. That change matched all 949 Eurostat outputs byte for byte and reduced the median paired time across nine automatic X-13 cases by 1.6% on macOS arm64. Forecast uncertainty is the next target. It accounted for at least 18% of the Austrian industrial production RSA5c stack samples in the preceding profile.

## Execution plan

1. Reuse scratch storage in SARIMA forecast uncertainty. Change the two covariance products to traverse contiguous entries in their inner loops while each entry still accumulates terms in ascending `k` order. Preserve the two-product association, separate multiply and add, signed-zero behavior, diffuse thresholds, and forecast variance formulas.
2. Build both versions with the same compiler, OpenBLAS provider, and R wrapper. Compare serialized raw and normalized results, warnings, and failures on the 949 Eurostat cases. Run the core Release suite and compare a direct forecast-uncertainty fixture covering monthly and quarterly data, log and level output, regressors, and multiple horizons. Alternate warmed single-threaded baseline and candidate calls for the previously measured automatic X-13 cases and controls. Report measured kernel and end-to-end effects separately.
3. Review the existing exact-ARMA likelihood, outlier-refit, and scan caches. Collect targeted trial counts for repeated stationary likelihood evaluations and compare the potential exact reuse with the cost of checking it. Use the existing cache boundaries and preserve all logical optimizer evaluations and scan decisions when judging candidates.
4. Evaluate broader OpenMP use as the final step. Map existing parallel regions and inspect the dominant serial kernels for independent output work. Measure two- and four-thread execution against one thread on the same fixtures, with OpenBLAS held to one thread. Prototype only a plausible isolated unit in a temporary build, compare bit patterns across thread counts, and record the workload size at which any benefit appears. Rank package-wide opportunities by measured impact, synchronization cost, and the ability to preserve ordering and interrupt behavior.

## Forecast uncertainty results

The implementation reuses the state, gain, and covariance scratch buffers for the life of a forecast. It updates diffuse covariance entries in place and retains the original thresholds and update order. Both products in `(T P) T′` now walk contiguous rows. Each result entry still starts at positive zero and adds the same products in the same order. See [sarima_forecast_uncertainty.cpp](https://github.com/statistikat/kalos/blob/29127cc231538f1ec35a7b83f37bef6504003df6/src/sarima_forecast_uncertainty.cpp).

The OpenMP-enabled Release build passed **104 of 104 C++ tests**. The serial comparison matched **all 949 Eurostat cases** byte for byte, including unsuccessful cases and warnings. The direct fixture matched **144** combinations of monthly and quarterly data, seasonal and nonseasonal models, level and log forecasts, regressors, and horizons of zero, one, and thirteen periods. On macOS arm64 with Clang 23.1.5 and OpenBLAS 0.3.34, the 144-call kernel benchmark took **482.3 → 305.0 ms** at the median after warm-up, a **36.8% reduction**.

| End-to-end fit | Baseline median | Candidate median |
| --- | ---: | ---: |
| Austrian industrial production, X-13 RSA3 | 150.0 ms | 136.5 ms |
| Austrian industrial production, X-13 RSA4 | 111.5 ms | 100.9 ms |
| Austrian industrial production, X-13 RSA5c | 142.9 ms | 131.2 ms |
| North Macedonian industrial production, X-13 RSA4 | 122.5 ms | 105.5 ms |
| Cyprus aviation, X-13 RSA3 | 1,447.4 ms | 1,438.2 ms |
| Austrian industrial production, TRAMO RSAfull control | 30.15 ms | 30.24 ms |
| Austrian industrial production, X-13 RSA0 control | 6.48 ms | 6.57 ms |

Seven alternating single-threaded timing rounds covered nine automatic X-13 cases and two controls. The median paired reduction in the sum of the nine automatic fit times was **2.1%**. Each timed public result also matched its recorded bytes.

## Exact likelihood reuse results

The existing [general likelihood cache](https://github.com/statistikat/kalos/blob/29127cc231538f1ec35a7b83f37bef6504003df6/src/arma_optimizer.cpp) keys exact coefficient bits within an exact response, design, and differencing problem. The [X-13 outlier caches](https://github.com/statistikat/kalos/blob/29127cc231538f1ec35a7b83f37bef6504003df6/src/x13_automatic.cpp) already reuse matching refits and candidate scans within a fit. The scan driver still applies each round's own cutoff.

The stationary BFGS probe recorded zero calls on the eleven timed cases. The pinned Levenberg–Marquardt likelihood provider was active. Its temporary trace recorded **58,662 trials** across **1,038 provider instances**, comprising 22,513 scalar or one-column trials and 36,149 multi-regressor trials. It found **zero repeated successful parameter vectors within a provider**, with about **9.5 ms** of aggregate key construction and lookup time. The traced fits matched the baseline results byte for byte. The measured within-provider cache opportunity is zero, so the existing caches supply the reuse for this workload. Cross-provider reuse would require a separate exact problem comparison.

## OpenMP evaluation

The current [parallel helper](https://github.com/statistikat/kalos/blob/29127cc231538f1ec35a7b83f37bef6504003df6/include/kalos/parallel.hpp) already serves independent X-11 filters and transformations, regression whitening channels, and prediction or forecast matrices. It uses a work threshold, disables nested teams, and calls the host interrupt between bounded chunks. Increasing the thread count has little effect on serial estimation loops or on series too short to cross that threshold.

The best new single-fit candidate was the [X-13 outlier scan](https://github.com/statistikat/kalos/blob/29127cc231538f1ec35a7b83f37bef6504003df6/src/outlier_scan_engine.cpp). Once the Ansley filter and regression projection are prepared, each position within a candidate type writes its own score, coefficient, and exclusion entry. The prototype used private buffers for each worker. The final winner search remained serial in the original type and position order, preserving tie and NaN handling.

### One-to-six-thread benchmark

The macOS arm64 host exposed eight logical CPUs. Kalos confirmed teams of one through six threads for both builds, and macOS scheduled the worker placement. After the first sweep showed that this OpenBLAS build follows `OMP_NUM_THREADS`, the reported sweep set OpenBLAS to one thread through its runtime API and verified that setting. OpenMP used passive waiting. These results compare the current forecast-optimized build with the temporary outlier-scan prototype.

The scan table reports median milliseconds per scan over 35 measurements per configuration. Each fixture used three candidate types. The prototype matched the original scan bit for bit at every thread count across all eight fixtures, including scores, coefficients, exclusions, and winners.

| Observations | Regressors | Original scan | Prototype 1 | 2 | 3 | 4 | 5 | 6 |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 96 | 0 | 0.148 | 0.149 | 0.151 | 0.150 | 0.149 | 0.148 | 0.153 |
| 96 | 6 | 0.216 | 0.216 | 0.222 | 0.223 | 0.231 | 0.222 | 0.231 |
| 252 | 0 | 1.124 | 1.113 | 0.772 | 0.585 | 0.485 | 0.433 | 0.450 |
| 252 | 6 | 1.710 | 1.680 | 1.035 | 0.766 | 0.622 | 0.768 | 0.695 |
| 720 | 0 | 9.521 | 9.452 | 5.289 | 3.830 | 3.054 | 3.138 | 3.167 |
| 720 | 6 | 16.583 | 16.707 | 9.178 | 7.119 | 5.994 | 7.099 | 6.581 |
| 1,440 | 0 | 38.568 | 38.557 | 20.545 | 14.767 | 12.009 | 12.286 | 12.072 |
| 1,440 | 6 | 70.178 | 69.915 | 39.170 | 30.912 | 25.547 | 28.289 | 27.378 |

The fit table reports median milliseconds per full R constructor-plus-fit call. Each cell shows **current / prototype**. Combined time is the median of each round’s sum across the three fits. All 108 timed fits matched the reference bytes, including normalized and raw outputs and warnings. Each configuration received one warm-up per case and three timed rounds with randomized order. One R worker ran a fit at a time.

| Threads | Cyprus aviation RSA3 | Croatia aviation RSA5c | Austrian industrial RSA5c | Current combined | Prototype combined |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 1,399.2 / 1,403.4 | 1,237.8 / 1,235.2 | 132.4 / 132.7 | 2,770.3 | 2,770.4 |
| 2 | 1,428.2 / 1,352.1 | 1,237.2 / 1,175.1 | 132.9 / 120.1 | 2,800.4 | 2,656.6 |
| 3 | 1,402.8 / 1,354.7 | 1,234.8 / 1,181.2 | 131.8 / 116.5 | 2,769.7 | 2,642.1 |
| 4 | 1,398.4 / 1,334.7 | 1,235.8 / 1,179.3 | 131.9 / 115.1 | 2,765.4 | 2,623.4 |
| 5 | 1,408.5 / 1,354.4 | 1,236.0 / 1,172.6 | 133.2 / 116.8 | 2,775.4 | 2,639.7 |
| 6 | 1,432.2 / 1,362.6 | 1,240.5 / 1,179.9 | 134.3 / 117.6 | 2,806.6 | 2,657.5 |

The prototype’s lowest observed combined fit median was at **4 threads**, **5.3%** lower than its own one-thread median. For the 252-observation scan with six regressors, the prototype ran in **1.680 ms** at one thread and **0.695 ms** at six, with the lowest scan median at **4 threads**.

### Production qualification

Kalos now scores independent position blocks with OpenMP. A factory requires at least 128 eligible positions and must meet the existing Kalos work threshold. Narrow windows and heavily excluded scans use the serial path. Workers use private scratch and the caller's floating-point environment. Interrupt checks run on the calling thread between bounded batches. The winner search keeps its original order.

The production implementation matched the pre-OpenMP, forecast-optimized build byte for byte on all 949 Eurostat cases at each thread count from one through six. Each configuration covered 937 successful and 12 unsuccessful cases. The comparison covered serialized raw and normalized results, warnings, and errors. The macOS arm64 run verified actual OpenMP team sizes and pinned and checked OpenBLAS at one thread.

All 104 OpenMP Release C++ tests passed. The outlier-scoring test also passed in a build compiled with OpenMP disabled. The new fixture checks all four candidate types, bit-for-bit scan tables and winners, short and mostly excluded windows, caller-thread interrupts, and nondefault rounding.

The production scan took **1.692 ms at one thread** and **0.647 ms at four threads** on the 252-observation, six-regressor fixture. Medians use 21 measurements per setting. All eight direct scan fixtures matched the original serial scan bytes.

### Full Eurostat end-to-end benchmark

The 3 December 2026 run compares the production scan with the preceding serial scan in the same forecast- and workspace-optimized Kalos build. Both builds retain OpenMP in the rest of the core. The 949-case panel covers monthly aviation and industrial production with the same X-13 and TRAMO presets used for qualification.

Each build and thread setting runs the panel once after two startup warm-up fits. Case batches and build order are interleaved, with one R worker fitting at a time. Timings cover Persephone3 construction and fit, including the R-to-Kalos path. Input preparation and output comparison happen outside the timer. The macOS arm64 host verifies actual OpenMP team sizes from one through six and explicitly sets OpenBLAS to one thread. OpenMP uses passive waiting.

The table sums measured fit latencies over the full panel, including the 12 unsuccessful cases. It excludes input preparation, parity checks, and startup, and reflects a single pass per configuration.

| OpenMP threads | Previous scan, full panel | Production, full panel | Full panel time reduction | Previous scan, X-13 | Production, X-13 |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 46.76 s | 46.87 s | -0.2% | 37.14 s | 37.23 s |
| 2 | 46.82 s | 42.83 s | +8.5% | 37.16 s | 33.19 s |
| 3 | 46.92 s | 41.53 s | +11.5% | 37.24 s | 31.87 s |
| 4 | 46.96 s | 40.69 s | +13.3% | 37.28 s | 31.01 s |
| 5 | 46.99 s | 41.57 s | +11.5% | 37.33 s | 31.89 s |
| 6 | 46.94 s | 42.33 s | +9.8% | 37.27 s | 32.01 s |

**4 threads** gave the lowest observed production total, **40.69 s**, 13.3% less than the preceding serial scan at the same setting and 13.2% less than the production one-thread run. The 438 X-13 cases went from **37.28 s to 31.01 s**. Of those, RSA3, RSA4, and RSA5c went from 31.71 s to 26.77 s. The 511 TRAMO cases use a separate scan and served as a control, totaling 9.67 s and 9.69 s. Among all 937 successful fits at this setting, the median was 19.17 → 18.82 ms and the 90th percentile was 126.12 → 99.47 ms.

All **11,388 timed calls** matched the reference bytes, including raw and normalized results, warnings, and errors. Each configuration returned 937 successful and 12 unsuccessful cases.

### Independent-series batch fitting

The public C++ [`kalos::fit_batch` API](https://github.com/statistikat/kalos/blob/29127cc231538f1ec35a7b83f37bef6504003df6/include/kalos/batch_fit.hpp) schedules indexed native fits dynamically across OpenMP workers, returns outcomes in input order, and retains fitting exceptions in their own slots. Workers inherit the calling thread’s floating-point environment and suppress nested Kalos teams. The interrupt callback stays on the calling thread between bounded groups. Callers configure the BLAS provider before launching the batch.

The full Eurostat benchmark used the 949 X-13 and TRAMO requests from the scan qualification. The temporary R harness deferred the native fit in each existing product entry point, ran the resulting native jobs through `fit_batch`, and replayed the same R wrappers on the calling thread. This keeps request parsing, reporting diagnostics, and host-object construction outside the native batch timer. Each pass included 937 native jobs and 12 validation refusals. OpenBLAS was verified at one thread on the macOS arm64 host, with one measured batch active at a time.

Each setting ran three times. The first round also overlapped C++ validation and is used only for parity. The table reports medians of the two isolated rounds. The final column adds native batch wall time, replay timing, and preparation measured once per setting. It excludes process startup and the byte comparison itself.

| OpenMP workers | Native batch | Native speedup vs. 1 | R replay | Prepare + fit + replay |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 36.80 s | 1.00× | 9.73 s | 47.68 s |
| 2 | 21.68 s | 1.70× | 9.69 s | 32.52 s |
| 3 | 15.67 s | 2.35× | 10.16 s | 26.98 s |
| 4 | 13.21 s | 2.79× | 9.74 s | 24.09 s |
| 5 | 12.50 s | 2.94× | 9.76 s | 23.42 s |
| 6 | 11.20 s | 3.29× | 9.78 s | 22.13 s |

The fastest native batch took **11.20 s at 6 workers**, versus **36.80 s at one worker**, a **3.29×** speedup. The lowest observed sum of all three harness phases was **22.13 s at 6 workers**, versus **47.68 s at one worker**. R replay includes work such as forecast uncertainty and output diagnostics.

All **17,082 results** matched the existing sequential R reference byte for byte across the three rounds and six settings. The comparison covered raw and normalized results, warnings, and errors. The C++ Release suite passed all 104 tests with OpenMP, and the batch test also passed with OpenMP disabled.

The public R implementation now runs the same panel through Persephone3.
On macOS arm64, the portable benchmark on the final GCC 16 build took
58.35 s sequentially and 28.96 s with six workers (2.01×) using the
ordinary R launcher and its bundled OpenMP runtime. An LLVM build with
a matched runtime took 53.71 s and 27.22 s (1.97×). These single-pass
timings include component construction, normalization and result hashing,
with one OpenBLAS thread.
SHA-256 comparisons agreed on all 949 requests, including the 937
successful raw and normalized fits and the 12 refusals. On a resumed run
Persephone3 retries failed series and reuses successful fits that are current.
[Public batch benchmark](backend-comparison/eurostat/open-points/benchmark-public-batch.R)

### Other parallelization opportunities

**Measure independent whitening columns on wide designs.** The prepared Kalman filter is read-only during column whitening and each worker can use private recurrence state. The team would run on every objective evaluation, so establish a crossover before enabling it. Keep the time recurrence and pivot selection serial. The ordinary X-11 filters already use the scheduler, and forecast covariance steps depend on the preceding state. High-order Lyapunov setup has independent matrix columns and is a lower-priority profiling target. BFGS and LM derivatives share ordered evaluation budgets, rejection records, and mutable workspaces, which makes solver-level threading a separate design change.

[Per-preset Eurostat benchmarks in the Kalos README](https://github.com/statistikat/kalos/blob/29127cc231538f1ec35a7b83f37bef6504003df6/README.md#eurostat-benchmark-by-preset)
