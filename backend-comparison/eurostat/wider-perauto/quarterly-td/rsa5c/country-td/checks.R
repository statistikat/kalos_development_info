# The archive predates joint estimation of the six calendar regressors.
# In both modes keep all 15 archived fits, including the two Malta
# probes that are no longer part of the full-sample decision procedure.
country_expected <- function(frozen, historical = FALSE) {
  key <- with(frozen, paste(indicator, geo, end_period, sep = "/"))
  full <- frozen$end_period == "2025-Q4"
  stopifnot(!anyDuplicated(key), length(key) == 15L, sum(full) == 7L,
            all(frozen$fit_route == "automatic_spec_x13_fit_only"),
            all(frozen$td_retained == 6L), all(frozen$quality_pass == !nzchar(frozen$quality_reasons)),
            all(is.na(frozen$endpoint_pass) == full))
  expected <- frozen[c("quality_pass", "quality_reasons", "endpoint_pass")]
  expected$probe <- FALSE
  if (!historical) {
    hr <- match("gdp/HR/2025-Q2", key)
    mt <- match("household_consumption/MT/2025-Q4", key)
    stopifnot(frozen$quality_pass[mt], frozen$quality_pass[hr], frozen$endpoint_pass[hr],
              frozen$residual_td_p[mt] > .05, frozen$ljung_box_p[hr] > .05)
    expected$quality_pass[c(hr, mt)] <- FALSE
    expected$quality_reasons[hr] <- "The Ljung-Box test detects residual autocorrelation."
    expected$quality_reasons[mt] <- "Trading-day effects remain in the adjusted series."
    expected$endpoint_pass[hr] <- FALSE
    expected$probe <- frozen$geo == "MT" & !full
    stopifnot(sum(expected$probe) == 2L)
  }
  expected
}

country_check_decisions <- function(actual, expected) {
  for (field in names(expected)) {
    stopifnot(identical(actual[[field]], expected[[field]]))
  }
}

# The R011 test is also checked separately on exactly the same working D11.
# Independent full fits can differ slightly in their D11 values. The maximum
# observed p difference was 2.87e-8 on Italian GDP.
country_compare_fit <- function(native, java) {
  stopifnot(is.ts(native$sa), is.ts(java$sa), identical(tsp(native$sa), tsp(java$sa)),
            length(native$sa) > 0L, all(is.finite(native$sa)),
            all(is.finite(java$sa)), max(abs(native$sa - java$sa)) <= 1e-10 * max(1, abs(java$sa)),
            identical(native$reasons, java$reasons), identical(native$model, java$model),
            length(native$terms) == 1L, length(java$terms) == 1L,
            native$terms == 6L, java$terms == 6L)
  for (field in c("td", "lb")) {
    a <- native[[field]]
    b <- java[[field]]
    limit <- if (field == "td") 5e-8 else 1e-10
    stopifnot(length(a) == 1L, length(b) == 1L, min(a, b) >= 0, max(a, b) <= 1,
              abs(a - b) <= limit, (a < .05) == (b < .05))
  }
}
