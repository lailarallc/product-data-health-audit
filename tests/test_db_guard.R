# tests/test_db_guard.R — the R load path refuses a local production tunnel.
#
# Run: Rscript tests/test_db_guard.R
#
# Exercises R/00_db_guard.R in isolation: no database, no pipeline. Also
# checks that R/01_load_raw.R calls the guard before dbConnect.

ROOT <- normalizePath(
  Sys.getenv("PROJECT_ROOT", unset = "."),
  winslash = "/", mustWork = FALSE)
source(file.path(ROOT, "R", "00_db_guard.R"))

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

refused <- function(host, port) {
  tryCatch({ assert_not_local_prod_tunnel(host, port); FALSE },
           error = function(e) grepl("Refusing DATABASE_URL", conditionMessage(e)))
}

Sys.unsetenv("ALLOW_PROD_DB")

cat("--- local tunnel ports are refused ---\n")
for (h in c("localhost", "LOCALHOST", "localhost.", "127.0.0.1", "127.0.1.1", "0", "0.0.0.0", "::1", "[::1]")) {
  for (p in c("5432", "5433", "5434", "15432", "15433")) {
    assert(sprintf("%s:%s refused", h, p), refused(h, p))
  }
}

cat("--- remote hosts and other local ports pass ---\n")
assert("CI-style remote host on 5432 passes", !refused("db.example.net", "5432"))
assert("remote IP on 5434 passes", !refused("10.0.0.5", "5434"))
assert("localhost on a non-tunnel port passes", !refused("localhost", "55432"))
assert("127.0.0.1 on 6543 passes", !refused("127.0.0.1", "6543"))
assert("a leading-zero port is the same port", refused("localhost", "05434"))
assert("a host that only starts with 'localhost' is not local",
       !refused("localhost.example.net", "5432"))

cat("--- override ---\n")
Sys.setenv(ALLOW_PROD_DB = "1")
assert("ALLOW_PROD_DB=1 lets localhost:5434 through", !refused("localhost", "5434"))
Sys.setenv(ALLOW_PROD_DB = "true")
assert("only ALLOW_PROD_DB=1 overrides", refused("localhost", "5434"))
Sys.unsetenv("ALLOW_PROD_DB")

cat("--- wiring in 01_load_raw.R ---\n")
src <- readLines(file.path(ROOT, "R", "01_load_raw.R"), warn = FALSE)
guard_line   <- grep("assert_not_local_prod_tunnel(", src, fixed = TRUE)
connect_line <- grep("dbConnect\\(\\s*$|dbConnect\\(\\s*Postgres", src)
assert("01_load_raw.R calls the guard", length(guard_line) == 1)
assert("the guard runs before the Postgres dbConnect",
       length(guard_line) == 1 && length(connect_line) >= 1 &&
         guard_line < min(connect_line))

cat(sprintf("\n%d passed, %d failed\n", pass, fail))
if (fail > 0L) quit(status = 1L)
