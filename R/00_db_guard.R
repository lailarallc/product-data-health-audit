# 00_db_guard.R — refuse a local production tunnel before R connects to Postgres.
#
# Sourced by R/01_load_raw.R. Base R only.
#
# A `fly proxy` to cinderhaven-db is opened on a local port, so a DATABASE_URL
# pointing at localhost on one of these ports is production in disguise. The
# ports are the ones fleet-ops' prod_guard is tested against
# (fleet-ops/prod_guard/test_prod_guard.py). Only LOCAL hosts are checked: CI's
# DATABASE_URL secret names a remote host and passes untouched. Override with
# ALLOW_PROD_DB=1, the fleet prod_guard's override.

PROD_TUNNEL_PORTS <- c(5432L, 5433L, 5434L, 15432L, 15433L)

is_local_db_host <- function(host) {
  h <- sub("\\.$", "", tolower(gsub("^\\[|\\]$", "", trimws(host))))
  h %in% c("", "0", "localhost", "::1", "::", "0.0.0.0") ||
    grepl("^127\\.", h) ||
    grepl("^::ffff:127\\.", h)
}

assert_not_local_prod_tunnel <- function(host, port) {
  if (identical(Sys.getenv("ALLOW_PROD_DB"), "1")) return(invisible(TRUE))
  if (is_local_db_host(host) && suppressWarnings(as.integer(port)) %in% PROD_TUNNEL_PORTS) {
    stop(sprintf(paste0(
      "Refusing DATABASE_URL on %s:%s: local port %s is where a fly proxy to ",
      "production listens. Use the SQLite export, or set ALLOW_PROD_DB=1 if you mean it."),
      host, port, port), call. = FALSE)
  }
  invisible(TRUE)
}
