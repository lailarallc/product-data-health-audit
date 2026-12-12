# tests/test_pager_language.R -- every reactable pager on the rendered pages
# reads "<start> to <end> of <total> rows", with no en or em dash.
#
# reactable builds the pager text in the browser from the "language" object
# in each table's widget JSON. A table without that object falls back to
# reactable's default, which puts an en dash between the row numbers. So the
# check is: every Reactable widget on report.html and dashboard.html carries
# pageInfo = "{rowStart} to {rowEnd} of {rows} rows", and no language string
# holds a dash.
#
# Run after the pipeline:  Rscript tests/test_pager_language.R

ROOT <- normalizePath(
  Sys.getenv("PROJECT_ROOT", unset = "."),
  winslash = "/", mustWork = FALSE)

WANT   <- "{rowStart} to {rowEnd} of {rows} rows"
DASHES <- paste0("[", intToUtf8(c(0x2013, 0x2014)), "]")  # en dash, em dash

pass <- 0L
fail <- 0L
assert <- function(desc, expr) {
  ok <- tryCatch(isTRUE(expr), error = function(e) FALSE)
  if (ok) pass <<- pass + 1L else {
    fail <<- fail + 1L
    cat(sprintf("  FAIL: %s\n", desc))
  }
}

for (page in c("report.html", "dashboard.html")) {
  cat(sprintf("--- %s ---\n", page))
  path <- file.path(ROOT, "quarto", page)
  assert(paste(page, "is rendered"), file.exists(path))
  if (!file.exists(path)) next
  html <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  widgets <- regmatches(html, gregexpr(
    '<script type="application/json" data-for="[^"]+">.*?</script>', html, perl = TRUE))[[1]]
  tables <- Filter(Negate(is.null), lapply(widgets, function(w) {
    js <- jsonlite::fromJSON(sub('^<script[^>]*>(.*)</script>$', "\\1", w),
                             simplifyVector = FALSE)
    if (identical(js$x$tag$name, "Reactable")) js$x$tag$attribs else NULL
  }))
  cat(sprintf("  %d reactable table(s)\n", length(tables)))
  assert(paste(page, "has at least one reactable table"), length(tables) > 0)
  for (i in seq_along(tables)) {
    lang <- tables[[i]]$language
    assert(sprintf("%s table %d: pager reads \"%s\"", page, i, WANT),
           identical(lang$pageInfo, WANT))
    assert(sprintf("%s table %d: no dash in any pager or language string", page, i),
           !any(grepl(DASHES, unlist(lang))))
  }
}

cat(sprintf("\n%d passed, %d failed\n", pass, fail))
if (fail > 0) quit(status = 1)
