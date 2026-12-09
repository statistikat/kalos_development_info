# A clean checkout contains only the verifier code. The full Eurostat inputs
# and fits are exercised by the archived replays, separately from this check.
script <- grep("^--file=", commandArgs(), value = TRUE)
stopifnot(length(script) == 1L)
here <- dirname(normalizePath(sub("^--file=", "", script), mustWork = TRUE))
quarterly <- file.path(here, "quarterly-td", "rerun.R")
automatic <- file.path(here, "quarterly-td", "rsa5c", "automatic")
pvalue <- file.path(automatic, "p-value.R")
for (path in c(file.path(here, "verify.R"), quarterly,
               file.path(automatic, "verify.R"), pvalue)) {
  invisible(parse(file = path))
}
gate <- new.env()
sys.source(quarterly, envir = gate)
sys.source(pvalue, envir = gate)

expect_error <- function(expr) {
  stopifnot(inherits(tryCatch({ force(expr); NULL }, error = identity), "error"))
}

r_lapack <- list(library = "/opt/R/lib/libRlapack.dylib")
accelerate <- list(provider = "R-configured BLAS/LAPACK",
  BLAS = "/System/Library/Frameworks/Accelerate.framework/Versions/A/libBLAS.dylib",
  LAPACK = r_lapack)
reference <- list(provider = "R-configured BLAS/LAPACK",
  BLAS = "/opt/R/lib/libRblas.0.dylib", LAPACK = r_lapack)
openblas <- modifyList(accelerate, list(provider = "OpenBLAS"))
mixed_openblas <- modifyList(accelerate, list(BLAS = "/usr/lib/libopenblas.so.0"))
unknown <- modifyList(accelerate, list(BLAS = "/opt/BLAS/libblas.dylib",
  LAPACK = list(library = "/opt/LAPACK/liblapack.dylib")))
stopifnot(gate$uses_r_numerical_libraries(accelerate),
  gate$uses_r_numerical_libraries(reference),
  !gate$uses_r_numerical_libraries(openblas),
  !gate$uses_r_numerical_libraries(mixed_openblas),
  !gate$uses_r_numerical_libraries(unknown))

# The difference exceeds the historical relative tolerance for this small
# p-value. Recognized R builds have a bounded scalar allowance only.
p <- 0.0367
roundoff_p <- p - 4.5e-10
same_p <- gate$same_archived_td_p
stopifnot(same_p(p, p, openblas),
  same_p(roundoff_p, p, accelerate), same_p(roundoff_p, p, reference),
  !same_p(roundoff_p, p, openblas), !same_p(roundoff_p, p, unknown),
  !same_p(roundoff_p, p, mixed_openblas),
  !same_p(p - 1e-5, p, accelerate),
  !same_p(0.05 - 1e-12, 0.05, accelerate),
  !same_p(Inf, p, accelerate), !same_p(c(p, p), p, accelerate),
  !same_p(NA_real_, p, accelerate), same_p(NA_real_, NA_real_, accelerate),
  !same_p(0.01i, 0.01, accelerate))
# Both the larger p-value witness and the separate F-statistic witness need
# the bounded allowance. OpenBLAS keeps the archived relative check.
same_f <- gate$same_archived_td_f
stopifnot(same_p(0.266423241788037, 0.266423251980803, accelerate),
  !same_p(0.266423241788037, 0.266423251980803, openblas),
  same_f(0.435391982663141, 0.435391991819291, accelerate),
  same_f(0.435391982663141, 0.435391991819291, reference),
  !same_f(0.435391982663141, 0.435391991819291, openblas),
  !same_f(0.435391982663141, 0.435391991819291, unknown),
  !same_f(0.435, 0.436, accelerate), !same_f(-1, -1, accelerate),
  !same_f(Inf, Inf, accelerate), !same_f(c(0.4, 0.4), 0.4, accelerate))
cat("Archived p-value, significance and F-statistic checks passed.\n")

old <- list(status = "review", reasons = "Residual trading-day evidence is unavailable.",
  screen = "fit", method = "x13", template = "rsa4")
diagnostic <- c(list(original_status = old$status, original_reasons = old$reasons),
  list(status = "adjusted", reasons = "", screen = "fit", method = "x13",
       template = "rsa4", calendar_check = "available", residual_td_statistic = 1.5,
       residual_td_p = stats::pf(1.5, 6, 52, lower.tail = FALSE),
       residual_td_source = "diagnostics/td.ftest.sa"))
check_diagnostic <- gate$verify_quarterly_diagnostic
check_diagnostic(old, diagnostic, diagnostic, character(), "fixture/XX")
expect_error(check_diagnostic(old, diagnostic, diagnostic, "x13_rsa5c", "fixture/XX"))
expect_error(check_diagnostic(old, diagnostic, modifyList(diagnostic, list(status = "review")),
  character(), "fixture/XX"))
wrong_p <- modifyList(diagnostic, list(residual_td_p = 0.9))
expect_error(check_diagnostic(old, wrong_p, wrong_p, character(), "fixture/XX"))
cat("Quarterly diagnostic-only replay checks passed.\n")

selected <- list(status = "adjusted", attempted = "x13_rsa5c",
  full_pass = TRUE, full_reasons = "", rsa5c_td_p = 0.2, earlier_fits = 2L,
  selected_fallback = "x13_rsa5c", returned_template = "rsa5c", reasons = "")
baseline_fit <- list(adjusted = c(9, 10, 11), forecasts = c(12, 13),
  params = list(template = "rsa4"), diagnostics = list())
direct_fit <- list(adjusted = c(10, 10, 10), forecasts = c(10, 10),
  params = list(template = "rsa5c"))
check_policy <- gate$verify_quarterly_policy
check_policy(selected, selected, baseline_fit, direct_fit, direct_fit, "fixture/XX")
expect_error(check_policy(selected, selected, baseline_fit, baseline_fit, direct_fit, "fixture/XX"))
expect_error(check_policy(selected, modifyList(selected, list(selected_fallback = "")),
  baseline_fit, direct_fit, direct_fit, "fixture/XX"))

no_selection <- modifyList(selected, list(selected_fallback = "", returned_template = "rsa4"))
check_policy(no_selection, no_selection, baseline_fit, baseline_fit, NULL, "fixture/XX")
expect_error(check_policy(no_selection, no_selection, baseline_fit, direct_fit, NULL, "fixture/XX"))
cat("Quarterly default-policy selection and returned-fit checks passed.\n")

# A deterministic refit supplies a held-back endpoint in this unit check.
# The same gate compares a real independent refit during an archived run.
input <- stats::ts(c(100, 110, 121, 120), start = c(2024, 1), frequency = 4)
periods <- paste0("2024-Q", 1:4)
gate$quarterly_refit_rsa5c <- function(sample) {
  stopifnot(length(sample) == 3L, identical(stats::end(sample), c(2024, 3)))
  list(adjusted = c(100, 110, 121))
}
full_fit <- list(adjusted = c(100, 110, 115.5, 120))
endpoint <- data.frame(end = "2024-Q3", status = "adjusted", reasons = "",
  accepted = TRUE, same_sign = TRUE, growth_then = 10, growth_final = 5, revision_pp = -5)
check_endpoints <- gate$quarterly_verify_endpoints
check_endpoints(input, periods, full_fit, endpoint, endpoint, "fixture/XX")
wrong_endpoint <- transform(endpoint, revision_pp = -4)
expect_error(check_endpoints(input, periods, full_fit, wrong_endpoint, wrong_endpoint, "fixture/XX"))
cat("Quarterly independent endpoint replay checks passed.\n")
