# Calculator smoke test. Runs the Shiny server for each app directory given,
# with the default inputs, renders every output, and prints the headline
# figures. Fails if any output errors on the first app, or if the headline
# figures differ between the two apps (branch vs main).
#
# Usage: Rscript scripts/calculator_smoke.R <branch_app_dir> [<main_app_dir>]
suppressPackageStartupMessages(library(shiny))

args <- commandArgs(trailingOnly = TRUE)
headline <- c("lead_total", "scale_2x", "scale_3x", "density_val",
              "cod_m1", "cod_m12", "cod_m18")

run_app <- function(dir) {
  src <- readLines(file.path(dir, "app.R"), warn = FALSE)
  ids <- unique(sub("^output[$]", "", regmatches(src, regexpr("output[$][A-Za-z0-9_]+", src))))
  res <- list(figures = list(), errors = character())
  testServer(shinyAppDir(dir), {
    session$flushReact()
    for (id in ids) {
      val <- tryCatch(output[[id]], error = function(e) structure(conditionMessage(e), class = "smoke_err"))
      if (inherits(val, "smoke_err")) res$errors <<- c(res$errors, paste0(id, ": ", val))
      else if (id %in% headline) res$figures[[id]] <<- as.character(val)
    }
  })
  res$n_outputs <- length(ids)
  res
}

b <- run_app(args[1])
cat("Branch app:", b$n_outputs, "outputs rendered\n")
for (id in headline) cat(sprintf("  %-12s %s\n", id, b$figures[[id]]))
fail <- FALSE
if (length(b$errors)) { cat("Output errors:\n", paste0("  ", b$errors, "\n")); fail <- TRUE }

if (length(args) > 1) {
  m <- run_app(args[2])
  cat("Main app headline figures:\n")
  for (id in headline) {
    same <- identical(b$figures[[id]], m$figures[[id]])
    cat(sprintf("  %-12s %-12s %s\n", id, m$figures[[id]], if (same) "same" else "DIFFERENT"))
    if (!same) fail <- TRUE
  }
}
if (fail) quit(status = 1)
cat("Calculator smoke test passed.\n")
