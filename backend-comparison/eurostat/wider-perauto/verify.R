# Verify archived monthly decisions and all frozen JSON-stat observations.
# Quarterly fits use the diagnostic-only and current-policy verifier.
verify_wider <- function(root, output = NULL) {
  library(persephone3)
  eu27 <- strsplit("AT BE BG CY CZ DE DK EE EL ES FI FR HR HU IE IT LT LU LV MT NL PL PT RO SE SI SK", " ")[[1L]]
  manifest <- do.call(rbind, lapply(c("monthly", "quarterly"), function(folder) {
    m <- read.csv(file.path(root, folder, "manifest.csv"))
    m$path <- file.path(root, folder, m$file)
    m
  }))
  expected <- c("retail", "construction", "tourism", "gdp", "household_consumption",
                "fixed_investment", "house_prices")
  stopifnot(nrow(manifest) == length(expected), setequal(manifest$indicator, expected),
            identical(sort(manifest$indicator[manifest$frequency == "M"]),
                      sort(c("retail", "construction", "tourism"))),
            all(manifest$calendar == ifelse(manifest$indicator == "house_prices", "none", "test")))
  check <- function(ok, id, message) {
    if (!isTRUE(ok)) stop(id, ": ", message, call. = FALSE)
  }

  endpoint_growth <- function(x, index) 100 * (as.numeric(x[index]) / as.numeric(x[index - 1L]) - 1)

  # Refit a selected alternative directly so an incorrect fit or an
  # off-by-one cutoff cannot pass merely because its own trace says it passed.
  verify_selected <- function(x, id, assessment, key) {
    trial <- assessment$fallback$attempts[[key]]
    accepted <- names(Filter(function(a) isTRUE(a$accepted), assessment$fallback$attempts))
    check(identical(accepted, key), id, "accepted attempt does not match selection")
    constructor <- switch(key, x13_rsa5c = perX13, tramoseats_rsa4 = perTramo)
    check(!is.null(constructor) && identical(trial$backend, "native"), id, "unexpected fallback")
    template <- if (key == "x13_rsa5c") "rsa5c" else "rsa4"
    check(identical(template, assessment$fit$specification$template), id, "unexpected effective template")
    refit <- function(input) {
      fit <- constructor(input, template = template, backend = "native")
      fit$run()
      releaseSnapshot(fit)$adjusted
    }
    full <- refit(x)
    check(identical(full, assessment$adjusted), id, "selected fit differs from a direct refit")
    ends <- trial$endpoints
    check(identical(ends$end, c("2024-12", "2025-06")) &&
          all(ends$status == "adjusted" & ends$accepted & ends$same_sign),
          id, "selected fit failed the two endpoint checks")
    for (j in seq_len(2L)) {
      n <- length(x) - c(12L, 6L)[j]
      cut <- window(x, end = time(x)[n])
      before <- endpoint_growth(refit(cut), n)
      final <- endpoint_growth(full, n)
      check(all(is.finite(c(before, final))) && sign(before) == sign(final) &&
            isTRUE(all.equal(c(before, final, final - before),
                             c(ends$growth_then[j], ends$growth_final[j], ends$revision_pp[j]),
                             tolerance = 1e-8)), id, "endpoint growth differs from direct refits")
    }
  }

  cases <- cells <- attempts <- endpoints <- list()
  for (i in seq_len(nrow(manifest))) {
    m <- manifest[i, ]
    payload <- jsonlite::fromJSON(m$path, simplifyVector = FALSE)
    sizes <- unlist(payload$size)
    dims <- unlist(payload$id)
    stopifnot(identical(tail(dims, 2), c("geo", "time")), all(head(sizes, -2) == 1))
    calendar <- m$calendar
    frequency <- if (m$frequency == "M") 12L else 4L
    periods <- unlist(lapply(2011:2025, function(year)
      sprintf(if (frequency == 12L) "%d-%02d" else "%d-Q%d", year, seq_len(frequency))))
    dates <- unlist(payload$dimension$time$category$index)
    stopifnot(all(periods %in% names(dates)))
    country <- unlist(payload$dimension$geo$category$index)
    value <- unlist(payload$value)
    flag <- unlist(payload$status)
    for (geo in eu27) {
      id <- paste(m$indicator, geo, sep = "/")
      # JSON-stat stores the final dimension contiguously, using zero-based indices.
      addr <- as.character(unname(country[geo] * tail(sizes, 1) + dates[periods]))
      x <- ts(as.numeric(value[addr]), start = c(2011, 1), frequency = frequency)
      flags <- as.character(flag[addr])
      if (!length(flags)) flags <- rep("", length(x))
      flags[is.na(flags)] <- ""
      cells[[id]] <- data.frame(indicator = m$indicator, geo, period = periods,
                                value = as.numeric(x), flag = flags)
      row <- data.frame(indicator = m$indicator, geo, frequency = m$frequency,
                        calendar, status = "no_data", outcome = "no_data", baseline_status = "no_data",
                        method = "", template = "", fallback = "", attempts = 0L,
                        observed = sum(is.finite(x)), expected = length(x), screen = "",
                        raw_qs_p = NA_real_, raw_friedman_p = NA_real_,
                        baseline_reasons = "", reasons = "")
      # Quarterly decisions are verified against their own diagnostic-only
      # and later stock-fallback archives after reconciling every raw cell.
      if (frequency == 4L) next
      if (any(is.finite(x))) {
        initial <- perAuto(x, calendar = calendar, backend = "native", fallback = "none")
        actual <- perAuto(x, calendar = calendar, backend = "native")
        key <- actual$fallback$selected
        row$baseline_status <- initial$status
        row$status <- actual$status
        row$screen <- actual$screen$decision
        row$raw_qs_p <- unname(actual$screen$tests["qs"])
        row$raw_friedman_p <- unname(actual$screen$tests["friedman"])
        reported_reasons <- function(a) {
          reasons <- if (a$screen$decision == "fit") setdiff(a$reasons, a$screen$reasons) else a$reasons
          paste(reasons, collapse = " | ")
        }
        row$baseline_reasons <- reported_reasons(initial)
        row$reasons <- reported_reasons(actual)
        for (candidate in names(actual$fallback$attempts)) {
          trial <- actual$fallback$attempts[[candidate]]
          trial_id <- data.frame(indicator = m$indicator, geo, candidate)
          attempts[[length(attempts) + 1L]] <- data.frame(trial_id, method = trial$method,
            template = trial$template, full_sample_pass = !length(trial$reasons),
            full_sample_reasons = paste(trial$reasons, collapse = " | "),
            endpoints_checked = nrow(trial$endpoints), accepted = trial$accepted)
          if (nrow(trial$endpoints)) endpoints[[length(endpoints) + 1L]] <-
            data.frame(trial_id[rep(1L, nrow(trial$endpoints)), ], trial$endpoints)
        }
        row$attempts <- length(actual$fallback$attempts)
        if (!is.null(actual$fit)) {
          row$method <- actual$fit$method
          row$template <- actual$fit$specification$template
          check(actual$fit$backend == "native" && row$method == actual$policy$method &&
                row$template == actual$policy$template, id, "inconsistent fitted specification")
        }
        if (!is.null(key)) {
          check(initial$status == "review" && actual$status == "adjusted", id, "invalid recovery")
          verify_selected(x, id, actual, key)
          row$fallback <- key
          row$outcome <- "fallback"
        } else {
          check(identical(actual$status, initial$status) && identical(actual$adjusted, initial$adjusted) &&
                identical(actual$diagnostics, initial$diagnostics), id, "unselected fallback changed output")
          row$outcome <- switch(actual$status, adjusted = "first_fit", review = "expert_review",
                                unadjusted = "unadjusted", stop("Unknown decision"))
        }
        if (row$status == "adjusted")
          check(identical(tsp(actual$adjusted), tsp(x)) && all(is.finite(actual$adjusted)),
                id, "incomplete observed-domain adjustment")
        if (anyNA(x)) check(actual$status == "review" && is.null(actual$fit), id, "gaps silently fitted")
      }
      cases[[id]] <- row
    }
    message(if (m$frequency == "Q") "Decoded frozen observations for " else "Refit and checked ", m$indicator)
  }
  cases <- do.call(rbind, cases)
  cells <- do.call(rbind, cells)
  compare_table <- function(reference, fields, keys, filename, monthly = FALSE) {
    recorded <- read.csv(file.path(root, filename), stringsAsFactors = FALSE,
                         na.strings = character(), check.names = FALSE)
    if (monthly) recorded <- subset(recorded, frequency == "M")
    key <- function(x) do.call(paste, c(x[keys], sep = "/"))
    ids <- key(reference)
    theirs <- key(recorded)
    check(!anyDuplicated(ids) && !anyDuplicated(theirs) && setequal(ids, theirs),
          filename, "case or period coverage differs")
    recorded <- recorded[match(ids, theirs), , drop = FALSE]
    for (field in fields) {
      check(field %in% names(recorded), filename, paste("missing field", field))
      expected <- reference[[field]]
      observed <- recorded[[field]]
      if (is.numeric(expected)) {
        observed <- as.numeric(observed)
        # Subtracting two nearly equal growth rates can move their revision
        # by a few binary64 ulps even when both endpoint fits agree.
        scale_floor <- if (filename == "endpoints.csv") 1 else .Machine$double.xmin
        equal <- (is.na(expected) & is.na(observed)) |
          (!is.na(expected) & !is.na(observed) &
           abs(expected - observed) <= 1e-12 * pmax(scale_floor, abs(expected)))
      } else {
        expected <- as.character(expected)
        expected[is.na(expected)] <- ""
        equal <- expected == as.character(observed)
      }
      bad <- which(!equal | is.na(equal))
      if (length(bad)) stop(filename, ": mismatch in ", field, " for ", ids[bad[1L]],
                            ": expected '", expected[bad[1L]], "', found '", observed[bad[1L]], "'")
    }
  }
  compare_table(cells, c("value", "flag"), c("indicator", "geo", "period"), "observations.csv")
  compare_table(cases, setdiff(names(cases), c("indicator", "geo")), c("indicator", "geo"),
                "decisions.csv", monthly = TRUE)
  attempts <- do.call(rbind, attempts)
  endpoints <- do.call(rbind, endpoints)
  trial_key <- c("indicator", "geo", "candidate")
  compare_table(attempts, setdiff(names(attempts), trial_key), trial_key, "attempts.csv")
  compare_table(endpoints, setdiff(names(endpoints), c(trial_key, "end")), c(trial_key, "end"), "endpoints.csv")
  print(with(cases, table(indicator, outcome)))
  cat(nrow(attempts), "fallback attempts and", nrow(endpoints), "endpoint records verified.\n")
  cat(nrow(cells), "observation values and flags and", nrow(cases), "monthly series decisions verified.\n")
  quarterly <- new.env(parent = globalenv())
  sys.source(file.path(root, "quarterly-td", "rerun.R"), envir = quarterly)
  quarterly$verify_quarterly(file.path(root, "quarterly-td"), output = output)
}

if (sys.nframe() == 0L) {
  script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
  root <- dirname(normalizePath(script, mustWork = TRUE))
  args <- commandArgs(trailingOnly = TRUE)
  if (length(args) > 1L || any(!grepl("^--output=.+", args))) stop("Use --output=DIR to save evidence.")
  verify_wider(root, if (length(args)) sub("^--output=", "", args) else NULL)
}
