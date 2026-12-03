# Kalos OpenMP source audit

Baseline `29127cc` includes the X-13 outlier-scan team and independent-series batch fitting. This audit covers all 101 files in `kalos/src`, including private headers. It considers work inside a single fit. Custom host callbacks, mutable model state, ordered reductions, and sequential selection gates stay on their original path. Threading is a candidate only where independent work is large enough to pay for scheduling.

## File-by-file assessment

| File | Assessment | Reason |
| --- | --- | --- |
| `arima_forecasts.cpp` | Defer | Forecast steps update lag history. Independent forecast-error terms are small and still need ordered summation. |
| `arma_diagnostics.cpp` | Keep serial | Residual moments and autocorrelations are ordered reductions. The customary lag set is small. |
| `arma_identification.cpp` | Keep serial | Controls Hannan–Rissanen and refinement stages. The parallel unit is each grid candidate in the owning selector. |
| `arma_information.cpp` | Defer | Likelihood and covariance assembly call several dependent operations. Score derivatives would need a separate pure evaluation interface. |
| `arma_objective.cpp` | Keep serial | Validates and dispatches a single objective point. Parallel work belongs in whitening or an independent caller. |
| `arma_optimizer.cpp` | Keep serial | The first evaluation, reflection mapping and fit-local cache mutate across BFGS calls. The search depends on previous objective outcomes. |
| `arma_parameters.cpp` | Keep serial | Reflection coefficients and stabilization recurse over small parameter blocks. |
| `arma_refinement.cpp` | Delegate to trial 1 | Starts, root handling and refinement depend on the previously accepted model. Pass an empty interrupt to the grid when the caller supplied none so its eligible candidates can use OpenMP. |
| `arma_residuals.cpp` | Already parallel | Standardization and missing-column corrections have independent output loops. Innovation computation is a time recurrence. |
| `calendar_generation.cpp` | Defer | Days and columns can be generated independently in places, but typical spans and column counts are small. Accumulated calendar adjustments retain their current order. |
| `combined_seasonality.cpp` | Keep serial | ANOVA and stable/moving/rank tests use short seasonal groups with ordered reductions. The few tests offer little per-call work. |
| `decompose_ucarima.cpp` | Keep serial | Polynomial decomposition and factor validation pass state through successive stages. |
| `differencing_decision.cpp` | Keep serial | Unit-root changes and repeated fits depend on the previous differencing decision. |
| `diffuse_state_space.cpp` | Defer | The diffuse filter advances a shared covariance and basis. Projected columns can be independent inside a step, but their small matrices favor existing kernels. |
| `estimation_control.cpp` | Defer | Multiple starts could be separated only after qualifying their eligibility, shared provider workspace and ordered pass records. Probe values are consumed by the pinned solver. |
| `fdlibm.cpp` | Keep serial | Scalar transcendental kernels and their polynomial evaluation order are called from higher-level loops. |
| `final_estimator.cpp` | Keep serial | A single final-estimation decision over the landed coefficients. |
| `final_information.cpp` | Defer | Stencil points can be independent for a pure caller. The callback contract, failed-probe fallback and call order are shared with stateful consumers. |
| `finite_state_factor.cpp` | Keep serial | Rank changes and QR compressions are tied to the previous filtering step. Small provider calls dominate any surrounding loop. |
| `forecast_arma_information.cpp` | Already parallel | Independent design columns use `parallel_for`. Forecast propagation within each column is recursive. |
| `forecast_information.cpp` | Already parallel | Future design and covariance output loops already use independent columns or rows. |
| `hannan_rissanen.cpp` | Keep serial | Autoregression stages and residual estimates depend on one another. Schedule independent candidate fits at the selector. |
| `hostlineage.cpp` | Keep serial | Scalar math and bit manipulation, with established operation order. |
| `hostlineage_internal.hpp` | Keep serial | Internal declarations and table layout for scalar math. |
| `hostlineage_tables.cpp` | Keep serial | Read-only constants and lookup tables. |
| `information.cpp` | Defer | Numerical stencils could run for explicitly pure objectives. Existing feasibility and budget semantics depend on evaluation order. |
| `initial_arma_identification.cpp` | Trial 1 | Fit independently within each grid. Publish candidate evidence, ties and the between-stage winner in the original order. |
| `interpolation_arma_information.cpp` | Defer | Independent observation queries are possible only after shared state-space preparation. Typical missing sets are small. |
| `interpolation_information.cpp` | Already parallel | Output fills use the existing helper. Keep query validation and shared preparation on the caller. |
| `joint_regression_information.cpp` | Defer | Independent cross-information output entries are feasible, but the parameter counts are small and provider calls dominate. |
| `linear_algebra.cpp` | Keep serial | It wraps individual provider operations and validates workspace. Outer teams should avoid nested BLAS threading. |
| `mlj_engine.hpp` | Keep serial | Whitening, triangular solves and filter coefficients recurse. Independent candidate or design vectors belong at callers. |
| `numerics.cpp` | Already parallel | Convolution and finite filters own partitioned output kernels. Retain ordered per-output sums and sparse shortcuts. |
| `optimizer.cpp` | Keep serial | Line search and gradient retries share the current point, budget and rejection records. |
| `outlier_detail.hpp` | Keep serial | Outlier selection and removal update the model. Low-level comparison and triangular routines have ordered arithmetic. |
| `outlier_scan_engine.cpp` | Already parallel | Eligible X-13 positions use bounded OpenMP blocks. Retain serial short scans, whitening initialization and the winner sweep. |
| `outlier_scoring.cpp` | Keep serial | Add/remove/refit rounds consume the previous winning scan and cutoff. Candidate scoring is already parallel in the scan engine. |
| `pinned_cholesky.hpp` | Keep serial | Small pinned matrix factorization has pivot and reduction order dependencies. |
| `prediction_arma_information.cpp` | Already parallel | Delta and covariance assembly already partition independent entries and columns. |
| `prediction_moments.cpp` | Already parallel | Independent transforms and matrix entries already use the scheduler. |
| `preparation.cpp` | Keep serial | Input validation and calendar bookkeeping are low-cost compared with fitting. |
| `regression_likelihood.cpp` | Already parallel | Independent whitening channels and covariance outputs already use the scheduler. Diffuse and finite time steps are sequential. |
| `regression_variable_tests.cpp` | Keep serial | Pending variable removals change the design and trigger dependent refits. |
| `residual_information.cpp` | Defer | Small output projections could run independently after fitting. Shared covariance and lag recursion account for the work. |
| `residual_trading_days_tests.cpp` | Defer | Seasonally adjusted and irregular regressions are independent when both are available, but this small diagnostic is generally below team setup cost. |
| `sarima_forecast_uncertainty.cpp` | Defer | A large Lyapunov matrix has independent entries, but elimination needs synchronization at each pivot and covariance updates at each date depend on the preceding state. The earlier serial locality change already reduced this kernel materially. |
| `sarima_forecast_uncertainty.hpp` | Keep serial | Declares the forecast-uncertainty entry point. The implementation owns any threading. |
| `sarima_stabilization.cpp` | Keep serial | Root transformations and stabilized coefficient reconstruction operate on small polynomials with fixed order. |
| `seats_extract_wk.cpp` | Defer | Some component projections could split, but spectral factors and present/forecast components share prepared estimators and diagnostics. |
| `sparse_history.cpp` | Keep serial | Diffuse history normalization and ordered transformations build on preceding pivots. |
| `special_functions.cpp` | Keep serial | Scalar distribution series and continued fractions use convergence recurrences. |
| `ssq_deviances.cpp` | Trial 4 | Whiten the response and design columns independently for sufficiently wide problems. Keep the pivoted QR, tolerances and residual assembly ordered. |
| `ssq_levmar.cpp` | Defer | Finite-difference columns look independent, but the provider owns mutable scratch and arbitrary callbacks. Damping retries and QR factorization remain ordered. |
| `state_space.cpp` | Keep serial | Prediction and filtering depend on the prior state. Large matrix work already delegates through the provider. |
| `tramo_airline_forecast.hpp` | Keep serial | The declaration and helpers use the prepared airline model. Forecast steps are short and recurrent. |
| `tramo_arma_selection.cpp` | Trial 3 | Hannan–Rissanen and fast BIC can run independently within each grid. Collect in grid order before stable sorting. |
| `tramo_calendar_f_test.cpp` | Defer | Fixed, independent likelihood comparisons may benefit for long designs. The small comparison set reuses baseline statistics and current calendar controls. |
| `tramo_differencing_battery.cpp` | Keep serial | The tests combine pinned thresholds in a prescribed order and rely on the current estimates. |
| `tramo_differencing_decision.cpp` | Keep serial | The accepted model controls the next differencing trial and mean check. |
| `tramo_final_estimation.cpp` | Keep serial | Each final-fit retry consumes deflated coefficients, information and gates from the preceding pass. |
| `tramo_fit.cpp` | Keep serial | Runs the transformation, differencing, ARMA, outlier and calendar stages in sequence. Independent full series already use the batch API. |
| `tramo_kernel_rounds.cpp` | Keep serial | Round and restart decisions update shared state and evidence. |
| `tramo_model_builder.cpp` | Keep serial | Small deterministic domain, parameter and variable conversion and sorting. |
| `tramo_outlier_rounds.cpp` | Keep serial | Each add, rollback and refit uses the current candidate mask and coefficients. Factory work is in the shared scan machine. |
| `tramo_outlier_scan.cpp` | Delegate to trial 5 | Round-zero preparation uses the shared scan table builder. Retain interpolation, differencing and winner search in order. |
| `tramo_regression_tests.cpp` | Keep serial | Regression and handover decisions consume the current model and fitted coefficient tests. |
| `tramo_scan_machine.hpp` | Trial 5 | Factory columns write disjoint score tables. Keep each column’s incremental sum of squares and the winner sweep serial. |
| `tramo_seasonal_f_test.cpp` | Keep serial | A lightweight single regression test over the working series and its seasonal contrasts. |
| `tramo_seasonal_spectrum.cpp` | Defer | Tukey or AR spectral positions have independent values once autocovariances are prepared. The standard frequency grid is small, including the final peaks reduction. |
| `tramo_seats_bridge.cpp` | Keep serial | Copies a fitted model and validates the decomposition input. |
| `tramo_seats_model_validator.cpp` | Keep serial | Delegates a small candidate validation and correction sequence. |
| `tramo_seats_pipeline.cpp` | Defer | Merging component rows can split by component after extraction, but typical horizons are short and status checks are cheap. |
| `tramo_tr0.cpp` | Keep serial | Runs one airline fit and constructs its residuals. The forecast recurrence consumes previous innovations. |
| `tramo_tr1_forecast.cpp` | Keep serial | Shared airline covariance and short-horizon projections have little parallel work. |
| `tramo_tr3_forecast.cpp` | Keep serial | Selected-model state and forecast errors advance in horizon order. Low-dimensional projections are small. |
| `tramo_transform_decision.cpp` | Defer | Separate seasonality statistics are possible, but short seasonal samples and ordered comparisons dominate. |
| `transformation_decision.cpp` | Defer | Level and log fits can be independent in a pure branch. Qualify hook and interrupt semantics separately from the concrete calendar battery. |
| `transforms.cpp` | Already parallel | Independent value transforms use `parallel_for` and ordered aggregation. |
| `vector_jacobian.cpp` | Defer | Evaluate columns concurrently only under a new purity contract. Existing failure, retry and callback semantics depend on order. |
| `x11_b_pass.cpp` | Keep serial | Orchestrates dependent filtering stages whose row-level kernels already partition work. |
| `x11_c_pass.cpp` | Keep serial | The next C table depends on the preceding trend, seasonal and correction outputs. |
| `x11_d_pass.cpp` | Keep serial | Final D passes reuse intermediate outputs in order. Threading belongs inside the already shared kernels. |
| `x11_filters.cpp` | Delegate | Symmetric filter application uses existing numerics and X-11 helpers. Filter construction is small. |
| `x11_initial.cpp` | Already parallel | Initial moving-average and adjustment outputs already partition rows. |
| `x11_mean_endpoints.cpp` | Keep serial | Two boundary windows do little work and preserve their sum order. |
| `x11_msr.cpp` | Already parallel | Independent ratio preparation uses the scheduler. MSR sums and classifications remain ordered. |
| `x11_msr_selection.cpp` | Already parallel | Pilot output rows already partition work. Filter detection still walks the prescribed candidates. |
| `x11_mstats.cpp` | Defer | Some diagnostic statistics are independent, but the short inputs and shared reductions make extra teams a low priority. |
| `x11_musgrave.cpp` | Defer | Endpoint kernels could split by endpoint, but there are few endpoints per fit and the inner sums are short. |
| `x11_normalization.cpp` | Already parallel | Independent normalization outputs use the scheduler. |
| `x11_replacement.cpp` | Already parallel | Replacement rows already run independently. Position handling and selection order remain fixed. |
| `x11_seasonal_endpoints.cpp` | Defer | Independent endpoint outputs are possible, but each seasonal phase contributes few values. |
| `x11_seasonal_plan.cpp` | Keep serial | Constructs a short plan of per-phase filters and records their choices. |
| `x11_seasonal_processing.cpp` | Already parallel | Independent seasonal phases and row outputs use the existing helper. |
| `x11_selection_pass.cpp` | Keep serial | Filter-length and adjustment choices depend on the current table and prior pass. Delegated kernels already use OpenMP. |
| `x11_sigma.cpp` | Already parallel | The central output loop is parallel. Dispersion estimates and window reductions retain order. |
| `x11_trend_selection.cpp` | Already parallel | Trend estimates and change outputs already split. The final length decision still uses ordered reductions. |
| `x13_allocation.cpp` | Defer | Some final table entries have disjoint writes, but back-transforms, deterministic effects and validation share staged outputs. |
| `x13_automatic.cpp` | Trial 2 | Easter arms and the trading-day pair are independent after serial preparation of their differenced designs. Update the live model only after ordered comparison. |
| `x13_estimated_calendar.cpp` | Trial 2 | Fit the level/log pair, trading-day pair and Easter candidates within their respective stages. Select with the existing ordered, strict AICc comparisons. |
| `x13_fit.cpp` | Keep serial | Orchestrates preadjustment, X-11 and restoration. Independent rows belong in delegated kernels. |

## Ranked trials

1. **X-13 ARMA candidate grids** in `initial_arma_identification.cpp`. Fits are coarse enough to split and appear before the heavy automatic X-13 landing stages.
2. **X-13 calendar model batteries** in `x13_automatic.cpp` and `x13_estimated_calendar.cpp`. Each fitted arm has independent numerical work after its inputs are prepared.
3. **TRAMO ARMA grids** in `tramo_arma_selection.cpp`. Independent candidate estimates with some scope for modern parallelism, though their fast BIC computation may leave little work.
4. **Stationary Kalman whitening by column** in `ssq_deviances.cpp`. The stage is hot on wide regressions but creates a team per optimizer evaluation.
5. **TRAMO outlier tables by factory** in `tramo_scan_machine.hpp`. The shared machine can split its small set of factories cheaply, though prior profiles place the entire scan phase in the low milliseconds on common lengths.

Each trial uses the existing ordered batch scheduler or bounded native work. Test with the production X-13 outlier scan enabled, and hold OpenBLAS at one thread. Use a matched baseline, compare complete serialized R results, and benchmark the routes that exercise each change before deciding whether to retain it. Deferred files above identify evidence or interface requirements and do not enter the implementation queue.

## Individual trial results

Each item was compared independently with the same production-scan baseline on macOS arm64 with R 4.5.2. The table sums the median constructor-plus-fit latencies of the selected Eurostat cases. Baseline and candidate each used four OpenMP threads, OpenBLAS verified at one thread, one warm-up per case, and five interleaved calls. Every warm-up and timed result matched the original serialized output byte for byte. The sample contains successful fits.

| Rank | Before | Trial | Time reduction | Decision |
| ---: | ---: | ---: | ---: | --- |
| 1 | 3,220.87 ms | 3,181.56 ms | +1.22% | Retained. The first run exposed a no-op interrupt wrapper that kept dispatch serial. The table uses the rerun after fixing that routing. |
| 2 | 1,965.58 ms | 1,855.92 ms | +5.58% | Retained. The affected automatic and stock calendar fits improved in every measured case. |
| 3 | 251.13 ms | 250.05 ms | +0.43% | Keep the original path. The aggregate change was small and several cases moved in opposite directions. |
| 4 | 3,243.39 ms | 3,487.57 ms | -7.53% | Keep the original path. A team per likelihood evaluation increased runtime even with reused scratch. |
| 5 | 184.77 ms | 182.74 ms | +1.10% | Retained for sufficiently long scans. The direct factory kernel gained across all three measured lengths. |

### Case medians

| Rank | Eurostat case | Before (ms) | Trial (ms) | Time reduction |
| ---: | --- | ---: | ---: | ---: |
| 1 | `avia_paoc/CY/perX13/rsa3` | 1,293.59 | 1,288.94 | +0.36% |
| 1 | `avia_paoc/HR/perX13/rsa4` | 589.74 | 577.71 | +2.04% |
| 1 | `avia_paoc/HR/perX13/rsa5c` | 1,107.07 | 1,098.41 | +0.78% |
| 1 | `sts_inpr_m/AT/perX13/rsa3` | 122.74 | 111.38 | +9.25% |
| 1 | `sts_inpr_m/AT/perX13/rsa5c` | 107.74 | 105.12 | +2.44% |
| 2 | `avia_paoc/HR/perX13/rsa2c` | 57.74 | 57.41 | +0.56% |
| 2 | `avia_paoc/HR/perX13/rsa4` | 589.09 | 575.78 | +2.26% |
| 2 | `avia_paoc/HR/perX13/rsa5c` | 1,110.83 | 1,034.55 | +6.87% |
| 2 | `sts_inpr_m/AT/perX13/rsa2c` | 20.25 | 19.25 | +4.89% |
| 2 | `sts_inpr_m/AT/perX13/rsa4` | 80.89 | 71.98 | +11.01% |
| 2 | `sts_inpr_m/AT/perX13/rsa5c` | 106.80 | 96.94 | +9.23% |
| 3 | `avia_paoc/FR/perTramo/rsa3` | 24.47 | 24.58 | -0.46% |
| 3 | `avia_paoc/FR/perTramo/rsafull` | 60.76 | 62.22 | -2.41% |
| 3 | `avia_paoc/HR/perTramo/rsa5` | 59.96 | 59.69 | +0.46% |
| 3 | `avia_paoc/EL/perTramo/rsafull` | 50.03 | 49.53 | +1.01% |
| 3 | `sts_inpr_m/AT/perTramo/rsa3` | 27.55 | 26.36 | +4.28% |
| 3 | `sts_inpr_m/AT/perTramo/rsafull` | 28.36 | 27.67 | +2.44% |
| 4 | `avia_paoc/CY/perX13/rsa3` | 1,300.26 | 1,459.86 | -12.27% |
| 4 | `avia_paoc/HR/perX13/rsa4` | 597.74 | 646.46 | -8.15% |
| 4 | `avia_paoc/HR/perX13/rsa5c` | 1,115.53 | 1,141.45 | -2.32% |
| 4 | `sts_inpr_m/AT/perX13/rsa3` | 122.45 | 124.19 | -1.42% |
| 4 | `sts_inpr_m/AT/perX13/rsa5c` | 107.42 | 115.62 | -7.63% |
| 5 | `avia_paoc/FR/perTramo/rsa1` | 12.35 | 12.32 | +0.27% |
| 5 | `avia_paoc/FR/perTramo/rsa3` | 23.99 | 24.00 | -0.03% |
| 5 | `avia_paoc/FR/perTramo/rsafull` | 60.80 | 59.91 | +1.45% |
| 5 | `avia_paoc/EL/perTramo/rsafull` | 49.69 | 49.06 | +1.26% |
| 5 | `sts_inpr_m/AT/perTramo/rsa1` | 9.55 | 9.36 | +2.03% |
| 5 | `sts_inpr_m/AT/perTramo/rsafull` | 28.38 | 28.08 | +1.09% |

### Direct kernels

The direct stationary whitening fixture uses 1,000 likelihood evaluations, 250 observations, 12 regressors, and a seasonal model. Separate baseline and trial executables used the same compiler flags and interleaved rounds. At four threads the median rose from **54.84 ms to 66.60 ms**, about **21% slower**, with bit-identical likelihood outputs.

For the TRAMO outlier table builder, the direct fixture uses additive outlier, level shift, and transitory change factories. Both table fields matched byte for byte. The four-thread candidate can use at most three workers here, one per factory.

| Observations | Before (ms per table) | Parallel factories (ms per table) | Time reduction |
| ---: | ---: | ---: | ---: |
| 252 | 0.0686 | 0.0385 | +43.80% |
| 720 | 0.5937 | 0.2253 | +62.06% |
| 1440 | 2.4690 | 0.9242 | +62.57% |

## Combined implementation at the two-thread default

The retained changes were combined and compared with the original build at two threads using the same paired timing protocol. The two X-13 samples share some cases.

| Sample | Before | Combined | Time reduction |
| --- | ---: | ---: | ---: |
| X-13 ARMA sample | 3,324.13 ms | 3,231.75 ms | +2.78% |
| X-13 calendar sample | 2,053.86 ms | 1,955.39 ms | +4.79% |
| TRAMO outlier sample | 187.25 ms | 187.79 ms | -0.29% |

The TRAMO end-to-end change at two threads was within a third of a percent. The direct factory kernel and the four-thread TRAMO sample support keeping the length guard.

## Numerical qualification

The combined build matched all 949 Eurostat cases at one, two, four, and six
OpenMP threads for 3,796 byte-for-byte comparisons. Each configuration
included 937 successful and 12 unsuccessful cases. The R harness checked
raw and normalized results, warnings, and errors and verified OpenBLAS
at one thread.

All 104 OpenMP Release tests passed. The four targeted Release tests for
X-13 ARMA identification, the X-13 Easter battery, stock X-13 calendar
selection, and TRAMO outlier scanning passed with OpenMP disabled.

[Qualified Kalos implementation](https://github.com/statistikat/kalos/commit/70826de9c1942ab7a2c6b4ac726f7ba09006456e) · [Refreshed per-preset benchmark tables](https://github.com/statistikat/kalos/blob/70826de9c1942ab7a2c6b4ac726f7ba09006456e/README.md#eurostat-benchmark-by-preset)
