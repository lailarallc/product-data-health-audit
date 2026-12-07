# tests/test_retailer_pnl_identity.R -- Retailer P&L: one 12-month window, and
# gross - trade spend - chargebacks = net contribution for every row.
#
# Checks the built frame (output/frames/retailer_pnl.rds) and, when the
# dashboard has been rendered, the P&L table as displayed in
# quarto/dashboard.html.
#
# Run after the pipeline:  Rscript tests/test_retailer_pnl_identity.R

suppressPackageStartupMessages({ library(dplyr); library(lubridate) })

ROOT <- normalizePath(
  Sys.getenv("PROJECT_ROOT", unset = "."),
  winslash = "/", mustWork = FALSE)
FRAMES <- file.path(ROOT, "output", "frames")

pass <- 0L
fail <- 0L
assert <- function(desc, expr) {
  ok <- tryCatch(isTRUE(expr), error = function(e) FALSE)
  if (ok) pass <<- pass + 1L else {
    fail <<- fail + 1L
    cat(sprintf("  FAIL: %s\n", desc))
  }
}

pnl <- readRDS(file.path(FRAMES, "retailer_pnl.rds"))

cat("--- frame: identity per row ---\n")
for (i in seq_len(nrow(pnl))) {
  r <- pnl[i, ]
  assert(paste0(r$retailer, ": components are whole dollars"),
         all(c(r$gross_revenue, r$trade_spend_total, r$chargeback_ttm) ==
               round(c(r$gross_revenue, r$trade_spend_total, r$chargeback_ttm))))
  assert(paste0(r$retailer, ": gross - trade - chargebacks = net contribution"),
         r$gross_revenue - r$trade_spend_total - r$chargeback_ttm ==
           r$net_contribution)
  assert(paste0(r$retailer, ": margin % = net contribution / gross"),
         abs(r$net_margin_pct_of_gross_revenue -
               r$net_contribution / r$gross_revenue) < 1e-12)
  assert(paste0(r$retailer, ": chargeback % uses the same chargebacks"),
         abs(r$chargeback_pct_of_revenue -
               r$chargeback_ttm / r$gross_revenue) < 1e-12)
}

cat("--- frame: chargeback window matches the revenue window ---\n")
start <- as.Date(pnl$cb_window_start[1])
end   <- as.Date(pnl$cb_window_end[1])
rev_end <- as.Date(pnl$revenue_window_end[1])
assert("chargeback window is 12 calendar months",
       interval(start, end) %/% months(1) == 11 && day(start) == 1 && day(end) == 1)
assert("chargeback window ends in the revenue window's last month",
       end == floor_date(rev_end, "month"))

raw <- readRDS(file.path(FRAMES, "raw_tables.rds"))
cb_raw <- raw$chargebacks |>
  mutate(month_date = ymd(paste0(month, "-01"))) |>
  filter(month_date >= start, month_date <= end)
assert("P&L chargebacks sum to the ledger's 12-month total (within rounding)",
       abs(sum(pnl$chargeback_ttm) - sum(cb_raw$amount)) <= nrow(pnl))

cat("--- dashboard: identity as displayed ---\n")
dash <- file.path(ROOT, "quarto", "dashboard.html")
if (!file.exists(dash)) {
  cat("  (skipped: quarto/dashboard.html not rendered)\n")
} else {
  html <- paste(readLines(dash, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  # The P&L reactable is the only table with a "Contribution before COGS" column.
  widgets <- regmatches(html, gregexpr(
    '<script type="application/json" data-for="[^"]+">.*?</script>', html, perl = TRUE))[[1]]
  pnl_json <- widgets[grepl('"Contribution before COGS"', widgets, fixed = TRUE)]
  assert("dashboard has exactly one P&L table", length(pnl_json) == 1)
  if (length(pnl_json) == 1) {
    js <- jsonlite::fromJSON(sub('^<script[^>]*>(.*)</script>$', "\\1", pnl_json),
                             simplifyVector = FALSE)
    cols <- js$x$tag$attribs$columns
    # Each column carries the cell text reactable shows ("cell").
    shown <- function(name) {
      col <- Filter(function(cl) identical(cl$id, name), cols)[[1]]
      suppressWarnings(as.numeric(gsub("[$,]", "", unlist(col$cell))))
    }
    g <- shown("Gross revenue"); t <- shown("Trade spend")
    cb <- shown("Chargebacks");  n <- shown("Contribution before COGS")
    assert("displayed P&L table has rows", length(g) > 0)
    assert("every displayed value parses as whole dollars",
           !anyNA(c(g, t, cb, n)) && length(unique(lengths(list(g, t, cb, n)))) == 1)
    assert("every displayed row: gross - trade - chargebacks = net contribution",
           all(g - t - cb == n))
  }
}

cat(sprintf("\n%d passed, %d failed\n", pass, fail))
if (fail > 0) quit(status = 1)
