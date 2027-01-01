# Verify the historical and current quarterly policies against frozen inputs.
# --check-baseline is for the original engine, before the TD diagnostic existed.
# With current packages, use the default mode. --output=DIR saves fresh evidence.
quarterly_check <- function(ok, id, message) {
  if (!isTRUE(ok)) stop(id, ": ", message, call. = FALSE)
}

quarterly_equal_fields <- function(actual, expected, fields, id) {
  for (field in fields) {
    quarterly_check(field %in% names(actual) && field %in% names(expected) &&
                    identical(actual[[field]], expected[[field]]),
                    id, paste("frozen field differs:", field))
  }
}

quarterly_close <- function(actual, expected, tolerance, id, field) {
  both_missing <- length(actual) == 1L && length(expected) == 1L &&
    is.na(actual) && is.na(expected)
  quarterly_check(both_missing || (length(actual) == 1L && length(expected) == 1L &&
    is.finite(actual) && is.finite(expected) && abs(actual - expected) <= tolerance),
    id, paste("frozen numeric field differs:", field))
}

# RSA4 diagnostics predate the near-unit MA forecast correction (GDP, LU).
# This archive can vary even with the same BLAS. Never accept a change of side
# at the 5% cutoff, including when a value lies exactly on the cutoff.
quarterly_compare_td_p <- function(actual, expected, id, field) {
  quarterly_close(actual, expected, 2e-8, id, field)
  if (is.na(actual) && is.na(expected) && !is.nan(actual) && !is.nan(expected)) return(invisible(NULL))
  quarterly_check(all(is.finite(c(actual, expected))) && min(actual, expected) >= 0 &&
                  max(actual, expected) <= 1 && (actual < 0.05) == (expected < 0.05),
                  id, paste(field, "invalid or 5% decision changed"))
}

# This gate compares the diagnostic-only lane with the no-fallback archive.
# The older archive predated quarterly TD diagnostics. Only that reason may
# be replaced, and its replacement must follow the actual 5% decision.
verify_quarterly_diagnostic <- function(archived, frozen, actual, attempts, id) {
  unavailable <- "Residual trading-day evidence is unavailable."
  significant <- "Trading-day effects remain in the adjusted series."
  quarterly_check(!length(attempts), id, "diagnostic-only lane attempted a fallback")
  quarterly_equal_fields(actual, archived, c("screen", "method", "template"), id)
  reasons <- strsplit(archived$reasons, " | ", fixed = TRUE)[[1L]]
  if (unavailable %in% reasons) {
    statistic <- actual$residual_td_statistic
    p <- actual$residual_td_p
    quarterly_check(identical(actual$calendar_check, "available") && is.finite(statistic) &&
                    statistic >= 0 && is.finite(p) && p >= 0 && p <= 1,
                    id, "required residual trading-day test unavailable")
    # Sixty quarterly observations, six weekday contrasts and differenced ARIMA errors.
    quarterly_close(p, pf(statistic, 6, 52, lower.tail = FALSE), 1e-8, id, "F(6,52) tail")
    reasons <- setdiff(reasons, unavailable)
    if (p < 0.05) reasons <- c(reasons, significant)
    quarterly_check(setequal(strsplit(actual$reasons, " | ", fixed = TRUE)[[1L]], reasons) &&
                    identical(actual$status, if (length(reasons)) "review" else "adjusted"),
                    id, "review reasons or status do not follow the updated TD diagnostic")
  } else {
    quarterly_equal_fields(actual, archived, c("status", "reasons"), id)
  }
  quarterly_equal_fields(actual, frozen,
    c("status", "reasons", "screen", "method", "template", "calendar_check", "residual_td_source"), id)
  # The archived fit used OpenBLAS. Keep decisions exact, and check the
  # provider-dependent archived statistics separately from the Java oracle.
  quarterly_close(actual$residual_td_statistic, frozen$residual_td_statistic,
                  1e-7 * (1 + abs(frozen$residual_td_statistic)), id, "residual TD statistic")
  quarterly_compare_td_p(actual$residual_td_p, frozen$residual_td_p, id, "residual TD p-value")
}

verify_quarterly_policy <- function(frozen, actual, baseline_fit, returned_fit, direct_fit, id) {
  quarterly_equal_fields(actual, frozen,
    c("status", "attempted", "full_pass", "full_reasons", "earlier_fits",
      "selected_fallback", "returned_template", "reasons"), id)
  quarterly_compare_td_p(actual$rsa5c_td_p, frozen$rsa5c_td_p, id, "RSA5c TD p-value")
  if (nzchar(actual$selected_fallback)) {
    fields <- c("adjusted", "forecasts", "params")
    quarterly_check(identical(actual$selected_fallback, "x13_rsa5c") &&
                    all(fields %in% names(direct_fit)) && all(fields %in% names(returned_fit)) &&
                    length(direct_fit$adjusted) > 0L && length(direct_fit$forecasts) > 0L &&
                    identical(returned_fit[fields], direct_fit[fields]) &&
                    !identical(returned_fit$adjusted, baseline_fit$adjusted),
                    id, "selected fit differs from the direct RSA5c refit")
  } else {
    quarterly_check(identical(returned_fit, baseline_fit), id, "unselected fallback changed returned fit")
  }
}

quarterly_read <- function(directory, filename) {
  read.csv(file.path(directory, filename), stringsAsFactors = FALSE)
}

quarterly_key <- function(rows) paste(rows$indicator, rows$geo, sep = "/")
quarterly_reasons <- function(result) {
  reasons <- result$reasons
  if (identical(result$screen$decision, "fit")) reasons <- setdiff(reasons, result$screen$reasons)
  paste(reasons, collapse = " | ")
}

quarterly_project_fit <- function(result) {
  list(adjusted = result$adjusted, forecasts = result$fit$forecasts,
       params = result$fit$params, diagnostics = result$diagnostics)
}

quarterly_refit_rsa5c <- function(input) {
  fit <- persephone3::perX13(input, template = "rsa5c", backend = "native")
  fit$run()
  list(adjusted = persephone3::releaseSnapshot(fit)$adjusted, forecasts = fit$forecasts,
       params = fit$params, td_p = fit$output$diagnostics[["td.ftest.sa"]]$pvalue)
}

quarterly_compare_java <- function(input, fit, id) {
  raw <- fit$output
  do.call(rbind, lapply(c(d11 = "td.ftest.sa", d13 = "td.ftest.i"), function(field) {
    table <- if (field == "td.ftest.sa") "d11" else "d13"
    component <- window(raw$results[[table]], start = start(input), end = end(input))
    if (isTRUE(raw$preadjustment$log)) component <- log(component)
    quarterly_check(identical(tsp(component), tsp(input)), id, "invalid TD diagnostic domain")
    java <- rjd3toolkit::td_f(component, model = "R011")
    native <- raw$diagnostics[[field]]
    quarterly_check(all(is.finite(c(native$value, native$pvalue, java$value, java$pvalue))),
                    id, paste(table, "non-finite diagnostic"))
    quarterly_close(native$value, java$value, 2e-8 * (1 + java$value), id, table)
    quarterly_close(native$pvalue, java$pvalue, 2e-8, id, paste(table, "p-value"))
    quarterly_check(identical(native$pvalue < 0.05, java$pvalue < 0.05),
                    id, paste(table, "5% decision differs from Java"))
    data.frame(id, table, native_f = native$value, java_f = java$value,
               native_p = native$pvalue, java_p = java$pvalue)
  }))
}

quarterly_verify_endpoints <- function(input, periods, full_fit, actual, frozen, id) {
  quarterly_check(identical(actual$end, frozen$end), id, "endpoint dates differ from archive")
  for (i in seq_len(nrow(frozen))) {
    a <- actual[i, ]
    f <- frozen[i, ]
    quarterly_equal_fields(a, f, c("status", "reasons", "accepted", "same_sign"), id)
    index <- match(f$end, periods)
    quarterly_check(!is.na(index) && index > 1L && index < length(input), id, "invalid cutoff date")
    earlier <- quarterly_refit_rsa5c(window(input, end = time(input)[index]))
    growth <- function(x) as.numeric(100 * (x[index] / x[index - 1L] - 1))
    independent <- c(growth(earlier$adjusted), growth(full_fit$adjusted))
    independent <- c(independent, independent[2L] - independent[1L])
    fields <- c("growth_then", "growth_final", "revision_pp")
    for (j in seq_along(fields)) {
      key <- fields[j]
      tolerance <- 1e-10 + 1e-8 * abs(f[[key]])
      quarterly_close(a[[key]], f[[key]], tolerance, id, key)
      quarterly_close(a[[key]], independent[j], tolerance, id, paste(key, "direct refit"))
    }
  }
}

verify_quarterly <- function(directory, check_baseline = FALSE, output = NULL) {
  root <- dirname(directory)
  archived <- subset(quarterly_read(root, "decisions.csv"), frequency == "Q")
  metadata <- quarterly_read(root, "quarterly/manifest.csv")
  observations <- quarterly_read(root, "observations.csv")
  observations <- observations[observations$indicator %in% metadata$indicator, ]
  groups <- split(observations, quarterly_key(observations))
  periods <- as.vector(outer(paste0("Q", 1:4), 2011:2025, function(q, y) paste(y, q, sep = "-")))
  ids <- quarterly_key(archived)
  stopifnot(length(ids) == 108L, all(table(archived$indicator) == 27L),
            !anyDuplicated(ids), setequal(ids, names(groups)))
  required <- grepl("Residual trading-day evidence is unavailable.", archived$reasons, fixed = TRUE)
  stopifnot(sum(required) == 78L,
            sum(archived$reasons == "Residual trading-day evidence is unavailable.") == 51L)
  aligned <- function(folder, filename) {
    rows <- quarterly_read(folder, filename)
    keys <- quarterly_key(rows)
    stopifnot(!anyDuplicated(keys), setequal(keys, ids))
    rows[match(ids, keys), ]
  }
  if (!check_baseline) {
    diagnostic <- aligned(directory, "decisions.csv")
    stock <- aligned(directory, "rsa5c/automatic/decisions.csv")
    endpoints <- quarterly_read(directory, "rsa5c/automatic/endpoints.csv")
    stopifnot(nrow(endpoints) == 6L, sum(nzchar(stock$attempted)) == 10L,
              identical(ids[nzchar(stock$selected_fallback)], "fixed_investment/FI"),
              identical(diagnostic$original_status, archived$status),
              identical(diagnostic$original_reasons, archived$reasons),
              identical(stock$baseline, diagnostic$status),
              identical(stock$baseline_reasons, diagnostic$reasons),
              identical(stock$baseline_td_p, diagnostic$residual_td_p))
  }
  cases <- lapply(seq_along(ids), function(i) {
    id <- ids[i]
    old <- archived[i, ]
    cells <- groups[[id]]
    quarterly_check(identical(cells$period, periods) && sum(is.finite(cells$value)) == old$observed &&
                    old$calendar == metadata$calendar[match(old$indicator, metadata$indicator)],
                    id, "input dates, coverage or calendar differ from the archive")
    if (!old$observed) {
      base_row <- list(status = "no_data", reasons = "", screen = "", method = "", template = "",
                       calendar_check = "", residual_td_statistic = NA_real_, residual_td_p = NA_real_,
                       residual_td_source = "")
      quarterly_equal_fields(base_row, old, c("status", "reasons", "screen", "method", "template"), id)
      if (check_baseline) return(NULL)
      policy_row <- list(status = "no_data", reasons = "", attempted = "", full_pass = NA,
                         full_reasons = "", rsa5c_td_p = NA_real_, earlier_fits = 0L,
                         selected_fallback = "", returned_template = "")
      verify_quarterly_diagnostic(old, diagnostic[i, ], base_row, character(), id)
      verify_quarterly_policy(stock[i, ], policy_row, NULL, NULL, NULL, id)
      quarterly_check(!id %in% quarterly_key(endpoints), id, "no-data case has frozen endpoint evidence")
      return(list(diagnostic = data.frame(id, base_row), policy = data.frame(id, policy_row), java = NULL))
    }
    x <- ts(cells$value, start = c(2011L, 1L), frequency = 4L)
    base <- persephone3::perAuto(x, backend = "native", method = "x13",
                                 calendar = old$calendar, fallback = "none")
    base_reasons <- quarterly_reasons(base)
    td <- base$diagnostics$engine$td_sa_all
    base_row <- list(status = base$status, reasons = base_reasons, screen = base$screen$decision,
      method = if (is.null(base$fit)) "" else base$policy$method,
      template = if (is.null(base$fit)) "" else base$policy$template,
      calendar_check = if (is.null(base$fit)) "" else base$diagnostics$calendar_check,
      residual_td_statistic = if (is.null(td)) NA_real_ else td$statistic,
      residual_td_p = if (is.null(td)) NA_real_ else td$pvalue,
      residual_td_source = if (is.null(td)) "" else td$source)
    if (!is.null(base$fit)) {
      quarterly_check(identical(tsp(base$adjusted), tsp(x)) && all(is.finite(base$adjusted)),
                      id, "incomplete diagnostic-only adjustment")
    }
    if (check_baseline) {
      quarterly_check(!length(base$fallback$attempts), id, "archived baseline attempted a fallback")
      quarterly_equal_fields(base_row, old, c("status", "reasons", "method", "template", "screen"), id)
      return(NULL)
    }
    verify_quarterly_diagnostic(old, diagnostic[i, ], base_row, names(base$fallback$attempts), id)
    java <- if (required[i]) quarterly_compare_java(x, base$fit, id)
    result <- persephone3::perAuto(x, backend = "native", method = "x13", calendar = old$calendar)
    audit <- result$fallback
    attempts <- names(audit$attempts)
    quarterly_check(!length(attempts) || identical(attempts, "x13_rsa5c"), id, "unexpected quarterly trial")
    trial <- audit$attempts$x13_rsa5c
    direct <- if (!is.null(trial)) quarterly_refit_rsa5c(x)
    policy_row <- list(status = result$status, reasons = quarterly_reasons(result),
      attempted = paste(attempts, collapse = " | "), full_pass = if (is.null(trial)) NA else !length(trial$reasons),
      full_reasons = paste(trial$reasons, collapse = " | "), rsa5c_td_p = if (is.null(trial)) NA_real_ else direct$td_p,
      earlier_fits = if (is.null(trial)) 0L else nrow(trial$endpoints),
      selected_fallback = paste(audit$selected, collapse = " | "),
      returned_template = if (is.null(result$fit)) "" else result$fit$specification$template)
    verify_quarterly_policy(stock[i, ], policy_row, quarterly_project_fit(base),
                            quarterly_project_fit(result), direct, id)
    expected_endpoints <- endpoints[quarterly_key(endpoints) == id, ]
    quarterly_check(nrow(expected_endpoints) == policy_row$earlier_fits, id, "endpoint coverage differs")
    if (nrow(expected_endpoints)) quarterly_verify_endpoints(x, periods, direct, trial$endpoints, expected_endpoints, id)
    list(diagnostic = data.frame(id, base_row), policy = data.frame(id, policy_row), java = java)
  })
  if (check_baseline) {
    cat("Verified the 108 archived quarterly cases with fallback disabled.\n")
    return(invisible(NULL))
  }
  evidence <- lapply(c("diagnostic", "policy", "java"), function(field) {
    do.call(rbind, lapply(cases, `[[`, field))
  })
  names(evidence) <- c("diagnostic", "policy", "java")
  stopifnot(nrow(evidence[[1L]]) == 108L, nrow(evidence[[2L]]) == 108L, nrow(evidence[[3L]]) == 156L)
  if (!is.null(output)) {
    dir.create(output, recursive = TRUE, showWarnings = FALSE)
    for (i in seq_along(evidence)) {
      name <- c("quarterly-diagnostic-decisions.csv", "quarterly-policy-decisions.csv", "quarterly-java-tests.csv")[i]
      write.csv(evidence[[i]], file.path(output, name), row.names = FALSE, na = "")
    }
  }
  cat("Verified 108 diagnostic-only and current-policy quarterly cases, 10 trials and 6 endpoint refits.\n")
  cat("Native and Java decisions agree for all 156 component TD tests.\n")
  invisible(evidence)
}

if (sys.nframe() == 0L) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
  directory <- dirname(normalizePath(script, mustWork = TRUE))
  args <- commandArgs(trailingOnly = TRUE)
  output <- sub("^--output=", "", grep("^--output=", args, value = TRUE))
  baseline <- "--check-baseline" %in% args
  if (length(output) > 1L || any(!nzchar(output)) || anyDuplicated(args) ||
      any(!grepl("^(--check-baseline$|--output=)", args)) || (baseline && length(output))) {
    stop("Use --check-baseline with the historical engine or --output=DIR with current packages.")
  }
  verify_quarterly(directory, baseline, if (length(output)) output else NULL)
}
