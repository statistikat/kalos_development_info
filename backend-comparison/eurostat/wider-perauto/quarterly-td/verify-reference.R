# Historical entry point. Query the original diagnostic with fallback disabled,
# then verify the current policy and its selected fit separately.
script <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
directory <- dirname(normalizePath(script, mustWork = TRUE))
source(file.path(directory, "rerun.R"), local = TRUE)
pairs <- verify_quarterly(directory)$java
stopifnot(nrow(pairs) == 156L, all(table(pairs$id) == 2L),
          !anyDuplicated(pairs[c("id", "table")]),
          all(is.finite(as.matrix(pairs[c("native_f", "java_f", "native_p", "java_p")]))))
errors <- data.frame(f_error = abs(pairs$native_f - pairs$java_f),
                     p_error = abs(pairs$native_p - pairs$java_p))
print(aggregate(errors, list(component = pairs$table), max), digits = 9)
