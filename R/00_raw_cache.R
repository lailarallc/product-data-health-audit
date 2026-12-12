# 00_raw_cache.R — should run_all.R skip the load step and use the cached RDS?
#
# Sourced by R/run_all.R. Base R only.
#
# With DATABASE_URL set, the load always runs (Postgres is the source). Without
# it, the committed cache (output/frames/raw_tables.rds) is used, unless a
# SQLite export (data/cinderhaven_product_master.db, written by
# scripts/export_from_postgres.py) is newer than the cache: then the export is
# fresher data and 01_load_raw.R reloads from it, rewriting the cache.

use_cached_raw <- function(rds_path, sqlite_path,
                           db_url = Sys.getenv("DATABASE_URL")) {
  if (nzchar(db_url)) return(FALSE)
  if (!file.exists(rds_path)) return(FALSE)
  if (file.exists(sqlite_path) &&
      isTRUE(file.mtime(sqlite_path) > file.mtime(rds_path))) return(FALSE)
  TRUE
}
