# tests/test_raw_cache.R — run_all.R prefers a newer SQLite export over the cache.
#
# Run: Rscript tests/test_raw_cache.R
#
# Exercises R/00_raw_cache.R in isolation on temp files: no database, no
# pipeline. Also checks that run_all.R gates the load step on it.

ROOT <- normalizePath(
  Sys.getenv("PROJECT_ROOT", unset = "."),
  winslash = "/", mustWork = FALSE)
source(file.path(ROOT, "R", "00_raw_cache.R"))

pass <- 0L
fail <- 0L

assert <- function(desc, expr) {
  ok <- tryCatch(isTRUE(expr), error = function(e) FALSE)
  if (ok) {
    pass <<- pass + 1L
  } else {
    fail <<- fail + 1L
    cat(sprintf("  FAIL: %s\n", desc))
  }
}

dir <- tempfile("raw_cache_")
dir.create(dir)
rds <- file.path(dir, "raw_tables.rds")
db  <- file.path(dir, "export.db")
t0  <- as.POSIXct("2026-12-01 12:00:00", tz = "UTC")

make <- function(path, when) {
  writeLines("x", path)
  Sys.setFileTime(path, when)
}
reset <- function() unlink(c(rds, db))

cat("--- no DATABASE_URL ---\n")
reset(); make(rds, t0)
assert("cache only: use the cache", use_cached_raw(rds, db, ""))

reset()
assert("no cache: load", !use_cached_raw(rds, db, ""))

reset(); make(rds, t0); make(db, t0 + 3600)
assert("export newer than cache: load from the export", !use_cached_raw(rds, db, ""))

reset(); make(rds, t0 + 3600); make(db, t0)
assert("export older than cache: use the cache", use_cached_raw(rds, db, ""))

reset(); make(rds, t0); make(db, t0)
assert("same mtime: use the cache", use_cached_raw(rds, db, ""))

reset(); make(db, t0)
assert("export only, no cache: load", !use_cached_raw(rds, db, ""))

cat("--- DATABASE_URL set ---\n")
reset(); make(rds, t0 + 3600); make(db, t0)
assert("Postgres always loads, even with a fresh cache",
       !use_cached_raw(rds, db, "postgresql://db.example.net:5432/x"))

reset()
unlink(dir, recursive = TRUE)

cat("--- wiring in run_all.R ---\n")
src <- readLines(file.path(ROOT, "R", "run_all.R"), warn = FALSE)
assert("run_all.R sources 00_raw_cache.R",
       any(grepl("00_raw_cache.R", src, fixed = TRUE)))
assert("run_all.R gates the load step on use_cached_raw()",
       any(grepl("use_cached_raw(", src, fixed = TRUE)))
assert("the old file.exists-only skip is gone",
       !any(grepl("no DATABASE_URL, using cached RDS", src, fixed = TRUE)))

cat(sprintf("\n%d passed, %d failed\n", pass, fail))
if (fail > 0L) quit(status = 1L)
