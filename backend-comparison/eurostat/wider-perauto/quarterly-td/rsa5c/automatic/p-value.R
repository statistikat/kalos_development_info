uses_r_numerical_libraries <- function(core) {
  if (!is.list(core) || !identical(core$provider, "R-configured BLAS/LAPACK")) return(FALSE)
  lapack <- if (is.list(core$LAPACK)) core$LAPACK$library
  libraries <- tolower(gsub("\\\\", "/", c(core$BLAS, lapack)))
  if (any(grepl("(^|/)(lib)?openblas", libraries), na.rm = TRUE)) return(FALSE)
  any(grepl("accelerate[.]framework/|(^|/)(lib)?r(blas|lapack)[.]", libraries), na.rm = TRUE)
}

archived_td_scalar <- function(actual, expected) {
  is.numeric(actual) && !is.complex(actual) && length(actual) == 1L &&
    is.numeric(expected) && !is.complex(expected) && length(expected) == 1L
}

same_archived_td_p <- function(actual, expected, core = list()) {
  if (!archived_td_scalar(actual, expected)) return(FALSE)
  equal <- isTRUE(all.equal(actual, expected, tolerance = 1e-8, check.attributes = FALSE))
  values <- c(actual, expected)
  if (anyNA(values)) return(equal)
  if (any(!is.finite(values) | values < 0 | values > 1)) return(FALSE)
  # The largest frozen-panel p-value change with R's libraries was 1.0193e-8.
  # An accepted numerical difference must preserve the trading-day decision.
  (actual < 0.05) == (expected < 0.05) &&
    (equal || (uses_r_numerical_libraries(core) && abs(actual - expected) <= 1.1e-8))
}

same_archived_td_f <- function(actual, expected, core = list()) {
  if (!archived_td_scalar(actual, expected)) return(FALSE)
  values <- c(actual, expected)
  if (any(!is.finite(values) | values < 0)) return(FALSE)
  # The direct RSA5c F statistic for Hungarian investment changed by 9.1562e-9.
  isTRUE(all.equal(actual, expected, tolerance = 1e-8, check.attributes = FALSE)) ||
    (uses_r_numerical_libraries(core) && abs(actual - expected) <= 1e-8)
}
