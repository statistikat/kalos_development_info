# Independently reconstruct the inputs from Eurostat JSON-stat and verify the
# fitted residual-TD statistics against JDemetra+. Compare with an otherwise
# identical forced weekday block that has no national holidays.
library(persephone3)
here <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))))
source(file.path(here, "checks.R"), local = TRUE)
args <- commandArgs(trailingOnly = TRUE)
historical <- "--historical" %in% args
output <- sub("^--output=", "", grep("^--output=", args, value = TRUE))
stopifnot(all(grepl("^(--historical$|--output=.+)", args)), length(output) <= 1L, !anyDuplicated(args))
panel <- file.path(here, "../../..")
stock <- read.csv(file.path(here, "../automatic/decisions.csv"))
targets <- subset(stock, attempted == "x13_rsa5c" & !full_pass)
stopifnot(nrow(targets) == 7L, length(unique(targets$geo)) == 6L)
periods <- sprintf("%d-Q%d", rep(2011:2025, each = 4L), 1:4)
days <- c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat")

read_series <- function(indicator, geo) {
  data <- jsonlite::fromJSON(file.path(panel, "quarterly", paste0(indicator, ".json")),
                             simplifyVector = FALSE)
  stopifnot(identical(tail(unlist(data$id), 2), c("geo", "time")),
            all(head(unlist(data$size), -2) == 1))
  positions <- unlist(data$dimension$time$category$index)[periods]
  country <- unlist(data$dimension$geo$category$index)[geo]
  keys <- as.character(country * tail(unlist(data$size), 1) + positions)
  values <- as.numeric(unlist(data$value)[keys])
  stopifnot(length(values) == 60L, all(is.finite(values)))
  ts(values, start = c(2011, 1), frequency = 4L)
}

# Apply the same 2000–2023 centering convention to ordinary Gregorian dates.
dates <- seq(as.Date("2000-01-01"), as.Date("2035-12-31"), by = "day")
years <- as.integer(format(dates, "%Y"))
quarters <- (as.integer(format(dates, "%m")) - 1L) %/% 3L + 1L
counts <- unclass(table(4L * years + quarters, format(dates, "%u")))
contrasts <- sweep(counts[, 1:6], 1, counts[, 7], "-")
quarter_index <- rep(1:4, 36L)
for (q in 1:4) {
  rows <- quarter_index == q
  means <- colMeans(contrasts[rows & rep(2000:2035, each = 4L) <= 2023L, , drop = FALSE])
  contrasts[rows, ] <- sweep(contrasts[rows, , drop = FALSE], 2, means)
}
colnames(contrasts) <- days
generic <- ts(contrasts, start = c(2000, 1), frequency = 4L)

orders <- c("p", "d", "q", "bp", "bd", "bq")
fit_sample <- function(x, design, national) {
  screen <- persephone3:::auto_screen(x)
  stopifnot(screen$decision == "fit", !length(screen$flags))
  run <- function(backend) {
    fit <- perX13(x, template = "rsa5c", backend = backend,
                  td = td_context(x, td = design, method = "x13", test = "None"))
    withCallingHandlers(fit$run(), warning = function(w) stop(conditionMessage(w), call. = FALSE))
    if (!is.null(fit$result$status$code)) stopifnot(fit$result$status$code == "success")
    fit
  }
  obj <- run("native")
  quality <- persephone3:::auto_quality(obj, x, "test")
  raw_d11 <- obj$output$results$d11
  if (is.null(raw_d11)) raw_d11 <- obj$output$selection$d$tables$D11
  working <- window(raw_d11, start = start(x), end = end(x))
  m <- obj$output$model
  if (isTRUE(m$log)) working <- log(working)
  oracle <- rjd3toolkit::td_f(working, model = "R011")
  td <- quality$diagnostics$engine$td_sa_all
  sa <- releaseSnapshot(obj)$adjusted
  stopifnot(identical(sa, quality$adjusted), identical(tsp(sa), tsp(x)),
            is.finite(oracle$pvalue), is.finite(oracle$value), abs(td$pvalue - oracle$pvalue) < 2e-8,
            (td$pvalue < .05) == (oracle$pvalue < .05),
            abs(td$statistic - oracle$value) < 2e-8 * (1 + oracle$value))
  out <- list(sa = sa, td = td$pvalue, f = td$statistic, reasons = quality$reasons,
              lb = quality$diagnostics$engine$independence$pvalue,
              terms = sum(obj$output$external_regression$table$type == "TD"))
  stopifnot(out$terms == 6L)
  if (national) {
    stopifnot(identical(obj$output$scope, if (historical) "automatic_spec_x13_fit_only" else "external_regarima"))
    if (!historical) {
      ref <- run("rjd3")
      desc <- ref$output$preprocessing$description
      types <- vapply(desc$variables, function(v) v$type, "")
      labels <- vapply(desc$variables, function(v) v$name, "")
      jd <- ref$result$diagnostics
      out$model <- list(log = isTRUE(m$log), mean = isTRUE(m$mean),
        orders = as.integer(unlist(m[orders])), outliers = sort(as.character(m$variables$name)))
      fields <- ref$output$user_defined
      java <- list(sa = ref$adjusted, reasons = persephone3:::auto_quality(ref, x, "test")$reasons,
        td = jd[["diagnostics.td-sa-all"]]$pvalue, lb = jd$residuals.lb$pvalue,
        terms = fields$regression.ntd,
        model = list(log = desc$log, mean = "MEAN" %in% types,
          orders = as.integer(unlist(fields[paste0("arima.", orders)])),
          outliers = sort(unname(labels[types %in% c("TC", "LS", "AO", "SO")]))))
      country_compare_fit(out, java)
      out$java_sa <- java$sa
    }
  }
  out
}

evaluate <- function(x, design, national = FALSE, probe = FALSE) {
  full <- fit_sample(x, design, national)
  if (probe) stopifnot(length(full$reasons) > 0L)
  cutoffs <- "2025-Q4"
  if (!length(full$reasons) || probe) cutoffs <- c(cutoffs, "2024-Q4", "2025-Q2")
  do.call(rbind, lapply(cutoffs, function(cutoff) {
    n <- match(cutoff, periods)
    earlier <- n < length(x)
    fit <- if (earlier) fit_sample(window(x, end = time(x)[n]), design, national) else full
    growth <- function(y) as.numeric(100 * (y[n] / y[n - 1] - 1))
    then <- growth(fit$sa)
    final <- if (earlier) growth(full$sa) else NA_real_
    pass <- !length(fit$reasons)
    stopifnot(is.finite(then), !earlier || is.finite(final))
    if (earlier && national && !historical) {
      ref <- c(growth(fit$java_sa), growth(full$java_sa))
      stopifnot(max(abs(c(then, final) - ref)) < 1e-8, all(sign(c(then, final)) == sign(ref)))
    }
    data.frame(end_period = cutoff, residual_td_p = fit$td, residual_td_f = fit$f,
      ljung_box_p = if (length(fit$lb)) fit$lb else NA_real_,
      quality_pass = pass, quality_reasons = paste(fit$reasons, collapse = " | "),
      endpoint_growth_pct = then, full_fit_growth_pct = final,
      endpoint_pass = if (earlier) pass && sign(then) == sign(final) else NA,
      probe = earlier && probe)
  }))
}

calendars <- read.csv(file.path(here, "regressors.csv"))
reported <- read.csv(file.path(here, "fits.csv"))
decisions <- read.csv(file.path(here, "decisions.csv"))
stopifnot(nrow(decisions) == nrow(targets), !anyDuplicated(decisions[c("indicator", "geo")]))
expected <- country_expected(reported, historical)
national <- controls <- list()
for (i in seq_len(nrow(targets))) {
  case <- targets[i, ]
  x <- read_series(case$indicator, case$geo)
  rows <- calendars[calendars$geo == case$geo, ]
  stopifnot(identical(rows$period, sprintf("%d-Q%d", rep(2000:2035, each = 4L), 1:4)))
  design <- ts(as.matrix(rows[days]), start = c(2000, 1), frequency = 4L)
  actual <- evaluate(x, design, national = TRUE, probe = !historical && case$geo == "MT")
  idx <- which(reported$geo == case$geo & reported$indicator == case$indicator)
  stopifnot(setequal(reported$end_period[idx], actual$end_period))
  idx <- idx[match(actual$end_period, reported$end_period[idx])]
  country_check_decisions(actual, expected[idx, ])
  frozen <- reported[idx, ]
  if (historical) {
    for (field in c("residual_td_f", "residual_td_p", "ljung_box_p",
                    "endpoint_growth_pct", "full_fit_growth_pct")) {
      stopifnot(isTRUE(all.equal(actual[[field]], frozen[[field]],
                                 tolerance = 1e-8, check.attributes = FALSE)))
    }
  }
  decision <- decisions[decisions$geo == case$geo & decisions$indicator == case$indicator, ]
  stopifnot(nrow(decision) == 1L, decision$full_pass == frozen$quality_pass[1L],
            decision$country_td_p == frozen$residual_td_p[1L],
            decision$passes_all == (nrow(frozen) == 3L && all(frozen$endpoint_pass[-1L])))
  key <- case[c("indicator", "geo")]
  national[[i]] <- cbind(key, actual, row.names = NULL)
  controls[[i]] <- cbind(key, evaluate(x, generic), row.names = NULL)
}
national <- do.call(rbind, national)
controls <- do.call(rbind, controls)
stopifnot(nrow(national) == 15L, sum(national$probe) == (if (historical) 0L else 2L),
          nrow(controls) == (if (historical) 17L else 19L))
if (length(output)) {
  dir.create(output, recursive = TRUE, showWarnings = FALSE)
  stopifnot(normalizePath(output) != here)
  write.csv(national, file.path(output, "country-fits.csv"), row.names = FALSE, na = "")
  write.csv(controls, file.path(output, "controls.csv"), row.names = FALSE, na = "")
}
cat("Verified", sum(!national$probe), "national-calendar fits,", sum(national$probe),
    "additional Malta probes and", nrow(controls), "no-holiday controls.\n")
