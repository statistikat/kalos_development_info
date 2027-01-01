# Run after run.R. Refit directly from Eurostat JSON-stat and check the CSVs
# against the adjusted series, with JDemetra+ as the residual-TD reference.
library(persephone3)
script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
here <- dirname(normalizePath(script, mustWork = TRUE))
source(file.path(here, "automatic", "p-value.R"), local = TRUE)
core <- rkalos::core_version()
quarterly <- file.path(dirname(dirname(here)), "quarterly")
baseline <- subset(read.csv(file.path(dirname(here), "decisions.csv")),
                   original_missing_only & status == "review")
stopifnot(nrow(baseline) == 10L, all(baseline$calendar == "test"),
          all(baseline$reasons == "Trading-day effects remain in the adjusted series."))

data_files <- lapply(unique(baseline$indicator), function(indicator)
  jsonlite::fromJSON(file.path(quarterly, paste0(indicator, ".json")), simplifyVector = FALSE))
names(data_files) <- unique(baseline$indicator)
input <- function(indicator, geo) {
  data <- data_files[[indicator]]
  sizes <- unlist(data$size)
  stopifnot(identical(tail(unlist(data$id), 2L), c("geo", "time")),
            all(head(sizes, -2L) == 1L))
  periods <- unlist(lapply(2011:2025, function(year) sprintf("%d-Q%d", year, 1:4)))
  dates <- unlist(data$dimension$time$category$index)[periods]
  country <- unlist(data$dimension$geo$category$index)[geo]
  offsets <- as.character(country * tail(sizes, 1L) + dates)
  values <- as.numeric(unlist(data$value)[offsets])
  stopifnot(length(values) == 60L, all(is.finite(values)))
  ts(values, start = c(2011, 1), frequency = 4)
}

fit_sample <- function(x) {
  screen <- persephone3:::auto_screen(x)
  problems <- if (screen$decision != "fit") screen$reasons
  problems <- c(problems, screen$flags)
  fit <- perX13(x, template = "rsa5c", backend = "native")
  warnings <- character()
  withCallingHandlers({
    fit$run()
    quality <- persephone3:::auto_quality(fit, x, "test")
  }, warning = function(w) {
    warnings <<- c(warnings, paste("Fitting warning:", conditionMessage(w)))
    invokeRestart("muffleWarning")
  })
  reasons <- c(problems, warnings, quality$reasons)
  sa <- releaseSnapshot(fit)$adjusted
  stopifnot(identical(sa, quality$adjusted), identical(tsp(sa), tsp(x)))
  component <- window(fit$output$results$d11, start = start(x), end = end(x))
  # The diagnostic uses working D11. Growth uses the published final SA,
  # which can differ when a preadjustment effect is reapplied.
  stopifnot(identical(tsp(component), tsp(x)))
  if (isTRUE(fit$output$preadjustment$log)) component <- log(component)
  oracle <- rjd3toolkit::td_f(component, model = "R011")
  native <- quality$diagnostics$engine$td_sa_all
  stopifnot(is.finite(oracle$value), is.finite(oracle$pvalue),
            abs(native$statistic - oracle$value) < 2e-8 * (1 + oracle$value),
            abs(native$pvalue - oracle$pvalue) < 2e-8,
            (native$pvalue < .05) == (oracle$pvalue < .05))
  list(sa = sa, quality_pass = !length(reasons), reasons = reasons,
       outliers = nrow(quality$diagnostics$outliers),
       f = native$statistic, p = native$pvalue,
       f_error = abs(native$statistic - oracle$value),
       p_error = abs(native$pvalue - oracle$pvalue))
}

growth <- function(x, k) {
  stopifnot(k > 1L, length(x) >= k, is.finite(x[k]), is.finite(x[k - 1L]), x[k - 1L] != 0)
  100 * (as.numeric(x[k]) / as.numeric(x[k - 1L]) - 1)
}

fits <- decisions <- list()
for (i in seq_len(nrow(baseline))) {
  row <- baseline[i, ]
  key <- row[c("indicator", "geo")]
  x <- input(row$indicator, row$geo)
  original <- perAuto(x, calendar = "test", method = "x13", backend = "native", fallback = "none")
  baseline_td <- original$diagnostics$engine$td_sa_all$pvalue
  stopifnot(original$status == "review", identical(original$fallback$baseline_reasons, row$reasons),
            abs(baseline_td - row$residual_td_p) < 1e-13)
  full <- fit_sample(x)
  cutoffs <- list("2024-Q4" = c(2024, 4), "2025-Q2" = c(2025, 2), "2025-Q4" = c(2025, 4))
  passes <- logical()
  for (period in names(cutoffs)) {
    sample <- window(x, end = cutoffs[[period]])
    final <- length(sample) == length(x)
    test <- if (final) full else fit_sample(sample)
    earlier <- growth(test$sa, length(sample))
    revised <- if (final) NA_real_ else growth(full$sa, length(sample))
    same <- if (final) NA else sign(earlier) == sign(revised)
    pass <- if (final) NA else test$quality_pass && same
    passes[period] <- if (final) test$quality_pass else pass
    fits[[length(fits) + 1L]] <- data.frame(key, end_period = period, observations = length(sample),
      quality_pass = test$quality_pass, reasons = paste(test$reasons, collapse = " | "),
      residual_td_f = test$f, residual_td_p = test$p, outliers = test$outliers, endpoint_growth_pct = earlier,
      full_fit_growth_pct = revised, revision_pp = revised - earlier,
      same_sign = same, endpoint_pass = pass, f_error = test$f_error, p_error = test$p_error)
  }
  decisions[[i]] <- data.frame(key, baseline_td_p = baseline_td,
    full_sample_pass = unname(passes["2025-Q4"]), endpoint_2024_q4_pass = unname(passes["2024-Q4"]),
    endpoint_2025_q2_pass = unname(passes["2025-Q2"]), passes_all = all(passes))
}
fits <- do.call(rbind, fits)
decisions <- do.call(rbind, decisions)
print(decisions, row.names = FALSE)
print(subset(fits, !is.na(revision_pp), select = c(indicator, geo, end_period, endpoint_growth_pct,
  full_fit_growth_pct, revision_pp, same_sign, quality_pass)), row.names = FALSE, digits = 9)
print(subset(fits, !quality_pass, select = c(indicator, geo, end_period, reasons)), row.names = FALSE)
print(sapply(fits[c("f_error", "p_error")], max), digits = 9)

compare <- function(actual, filename, keys) {
  reported <- read.csv(file.path(here, filename), stringsAsFactors = FALSE)
  key <- function(rows) do.call(paste, c(rows[keys], sep = "/"))
  ids <- key(reported)
  stopifnot(!anyDuplicated(ids), !anyDuplicated(key(actual)), setequal(ids, key(actual)))
  reported <- reported[match(key(actual), ids), ]
  for (field in names(actual)) {
    a <- actual[[field]]
    b <- reported[[field]]
    ok <- if (field %in% c("residual_td_f", "residual_td_p")) {
      same <- if (field == "residual_td_f") same_archived_td_f else same_archived_td_p
      all(vapply(seq_along(a), function(i) same(a[i], b[i], core), logical(1)))
    } else if (is.numeric(a)) {
      identical(is.na(a), is.na(b)) && all(abs(a - b) <= 1e-9 * (1 + abs(a)), na.rm = TRUE)
    } else identical(a, b)
    if (!ok) stop(filename, " differs on ", field, call. = FALSE)
  }
}
compare(fits[setdiff(names(fits), c("f_error", "p_error"))], "fits.csv", c("indicator", "geo", "end_period"))
compare(decisions, "decisions.csv", c("indicator", "geo"))
cat("Verified all 30 fits, 20 endpoint comparisons, and 10 decisions.\n")
