# Run with the updated Persephone3 and rkalos packages installed. Frozen inputs
# resolve relative to this script and are read-only by default. To export the
# replay, pass --output=DIR for a separate results directory.
library(persephone3)
path <- grep("^--file=", commandArgs(), value = TRUE)
here <- dirname(normalizePath(sub("^--file=", "", path)))
args <- commandArgs(trailingOnly = TRUE)
output <- NULL
if (length(args)) {
  if (length(args) != 1L || !grepl("^--output=.+", args))
    stop("Use --output=DIR to write replay CSVs.", call. = FALSE)
  output <- sub("^--output=", "", args)
  if (!dir.exists(output)) dir.create(output, recursive = TRUE)
  output <- normalizePath(output, mustWork = TRUE)
  if (identical(output, here)) stop("The output directory must differ from the archive directory.", call. = FALSE)
}
source(file.path(here, "p-value.R"), local = TRUE)
core <- rkalos::core_version()
trial <- dirname(here)
prior <- dirname(trial)
source(file.path(prior, "rerun.R"), local = TRUE)
read <- function(dir, file) read.csv(file.path(dir, file), stringsAsFactors = FALSE)
frozen <- read(prior, "decisions.csv")
targets <- read(trial, "decisions.csv")
fits <- read(trial, "fits.csv")
obs <- read(dirname(prior), "observations.csv")
key <- function(x) paste(x$indicator, x$geo, sep = "/")
series <- split(obs, key(obs))
periods <- as.vector(outer(paste0("Q", 1:4), 2011:2025, function(q, y) paste(y, q, sep = "-")))
same <- function(x, y) isTRUE(all.equal(x, y, tolerance = 1e-8, check.attributes = FALSE))
join <- function(x) paste(x, collapse = " | ")
issues <- function(x) if (x$screen$decision == "fit") setdiff(x$reasons, x$screen$reasons) else x$reasons
td_only <- "Trading-day effects remain in the adjusted series."
stopifnot(nrow(frozen) == 108L, !anyDuplicated(key(frozen)), nrow(targets) == 10L,
          setequal(key(targets), key(frozen)[frozen$reasons == td_only]),
          nrow(fits) == 30L, !anyDuplicated(paste(key(fits), fits$end_period)))

verify <- function(i) {
  old <- frozen[i, ]
  id <- key(old)
  input <- series[[id]]
  stopifnot(identical(input$period, periods), sum(is.finite(input$value)) == old$observed)
  row <- data.frame(old[c("indicator", "geo", "calendar", "observed")], baseline = old$status,
    baseline_reasons = old$reasons, baseline_td_p = old$residual_td_p, status = "no_data",
    attempted = "", full_pass = NA, full_reasons = "", rsa5c_td_p = NA_real_,
    earlier_fits = 0L, selected_fallback = "", returned_template = "", reasons = "")
  endpoints <- NULL
  if (!old$observed) {
    stopifnot(id == "house_prices/EL", old$status == "no_data")
    return(list(row = row, endpoints = endpoints))
  }
  x <- ts(input$value, start = c(2011, 1), frequency = 4)
  base <- perAuto(x, backend = "native", calendar = old$calendar, fallback = "none")
  result <- perAuto(x, backend = "native", calendar = old$calendar)
  check <- function(ok, message) if (!isTRUE(ok)) stop(id, ": ", message, call. = FALSE)
  check(identical(base$status, old$status) && identical(join(issues(base)), old$reasons) &&
        identical(base$screen$decision, old$screen) && !length(base$fallback$attempts),
        "baseline no longer reproduces the previous quarterly run")
  if (!is.null(base$fit)) {
    quarterly_compare_td_p(base$diagnostics$engine$td_sa_all$pvalue, old$residual_td_p,
                           id, "baseline residual TD p-value")
  }
  audit <- result$fallback
  row$status <- result$status
  row$reasons <- join(issues(result))
  if (!is.null(result$fit)) row$returned_template <- result$fit$specification$template
  goal <- targets[key(targets) == id, ]
  if (nrow(goal)) {
    check(identical(names(audit$attempts), "x13_rsa5c"), "expected exactly one RSA5c attempt")
    attempt <- audit$attempts$x13_rsa5c
    row$attempted <- "x13_rsa5c"
    ref <- fits[key(fits) == id, ]
    full <- ref[ref$end_period == "2025-Q4", ]
    check(identical(attempt$accepted, goal$passes_all) && identical(join(attempt$reasons), full$reasons),
          "full fit or final selection differs from the frozen trial")
    direct <- perX13(x, template = "rsa5c", backend = "native")
    direct$run()
    test <- direct$output$diagnostics[["td.ftest.sa"]]
    check(same_archived_td_p(test$pvalue, full$residual_td_p, core),
          "direct candidate residual TD p-value differs from the frozen trial")
    check(same_archived_td_f(test$value, full$residual_td_f, core),
          "direct candidate residual TD F statistic differs from the frozen trial")
    row$rsa5c_td_p <- test$pvalue
    row$full_reasons <- join(attempt$reasons)
    row$full_pass <- !length(attempt$reasons)
    check(identical(row$full_pass, goal$full_sample_pass), "incorrect full-sample decision")
    ends <- attempt$endpoints
    row$earlier_fits <- nrow(ends)
    if (row$full_pass) {
      endpoints <- data.frame(indicator = old$indicator, geo = old$geo, ends)
      ref <- ref[match(c("2024-Q4", "2025-Q2"), ref$end_period), ]
      check(identical(ends$end, ref$end_period) && identical(ends$accepted, ref$endpoint_pass) &&
            identical(ends$status == "adjusted", ref$quality_pass) &&
            identical(ends$same_sign, ref$same_sign) && same(ends$growth_then, ref$endpoint_growth_pct) &&
            same(ends$growth_final, ref$full_fit_growth_pct) && same(ends$revision_pp, ref$revision_pp),
            "endpoint results differ from the frozen independent fits")
      for (j in seq_len(nrow(ends))) {
        reason <- c(if (nzchar(ref$reasons[j])) ref$reasons[j],
                    if (!ref$same_sign[j]) "Endpoint growth changed sign.")
        check(identical(ends$reasons[j], join(reason)), "endpoint reason differs")
      }
    } else check(!nrow(ends), "candidate with a failed full fit ran endpoint fits")
    if (goal$passes_all) {
      check(identical(audit$selected, "x13_rsa5c") && id == "fixed_investment/FI" &&
            identical(result$status, "adjusted") && row$returned_template == "rsa5c" &&
            !identical(base$adjusted, result$adjusted) && !is.null(direct$forecasts) &&
            identical(result$adjusted, releaseSnapshot(direct)$adjusted) &&
            identical(result$fit$forecasts, direct$forecasts), "returned fit differs from passing RSA5c")
      row$selected_fallback <- audit$selected
    }
  } else check(!length(audit$attempts), "unexpected quarterly fallback attempt")
  if (!nzchar(row$selected_fallback)) {
    check(is.null(audit$selected) && identical(base$status, result$status) &&
          identical(base$adjusted, result$adjusted) && identical(base$diagnostics, result$diagnostics) &&
          identical(base$fit$params, result$fit$params) &&
          identical(base$fit$forecasts, result$fit$forecasts), "unselected series changed fits")
    check(all(issues(base) %in% issues(result)), "lost a baseline review reason")
    if (!nrow(goal)) check(identical(base$reasons, result$reasons), "unattempted series changed reasons")
  }
  list(row = row, endpoints = endpoints)
}

results <- lapply(seq_len(nrow(frozen)), verify)
rows <- do.call(rbind, lapply(results, "[[", "row"))
endpoints <- do.call(rbind, lapply(results, "[[", "endpoints"))
stopifnot(nrow(endpoints) == 6L, sum(rows$earlier_fits) == 6L, sum(rows$status == "adjusted") == 48L,
          sum(rows$status == "review") == 54L, sum(rows$status == "unadjusted") == 5L,
          sum(rows$status == "no_data") == 1L, sum(nzchar(rows$selected_fallback)) == 1L)
if (!is.null(output)) {
  write.csv(rows, file.path(output, "replayed-decisions.csv"), row.names = FALSE, na = "")
  write.csv(endpoints, file.path(output, "replayed-endpoints.csv"), row.names = FALSE, na = "")
}
print(with(rows, table(baseline, status)))
