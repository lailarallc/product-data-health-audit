# Failures Log

Approaches that didn't work and why, so we don't repeat them.

---

### 2026-05-20 — PowerShell `>` redirect corrupts binary files

- **What happened:** Used `git show HEAD:output/frames/raw_tables.rds > output/frames/raw_tables.rds` in PowerShell to restore a file. The .rds file was silently converted to UTF-16LE encoding, making it unreadable by R.
- **Why it failed:** PowerShell's `>` operator (alias for `Out-File`) defaults to UTF-16LE encoding for all output, including binary data.
- **Fix:** Use `git restore --source HEAD -- path/to/file` instead, which writes raw bytes.
- **Tags:** powershell, git, binary-files, windows

### 2026-05-20 — Pass rate discrepancy: field-presence (60%) vs strict validation (0%)

- **What happened:** When recalibrating the Shiny calculator for 50 SKUs, a raw field-presence check showed ~60% of SKUs passing. But `R/02_build_frames.R` strict validation (GTIN check-digit verification + OneWorldSync registration status) produced a 0% pass rate.
- **Why it failed:** These are two different definitions of "pass." The strict check validates data correctness (check digits match, OWS registration complete), not just field presence. Every SKU in the 50-SKU dataset fails at least one strict validation.
- **Resolution:** Used 60% for Shiny defaults because 0% makes the sensitivity slider useless — users can't explore scenarios when every SKU already fails.
- **Tags:** data-validation, shiny, calibration, pass-rate

### 2026-05-20 — R segfault when invoked through Bash tool on Windows

- **What happened:** Running `"C:\Program Files\R\R-4.6.0\bin\Rscript.exe"` through the Bash tool caused a segfault.
- **Why it failed:** Likely a WSL/bash-to-Windows-exe interop issue. The Bash tool runs through a compatibility layer that doesn't handle Windows-native executables reliably.
- **Fix:** Use the PowerShell tool instead when invoking Windows-native R on this machine.
- **Tags:** R, windows, bash, powershell, tooling

### 2026-05-20 — showtext produces fuzzy chart rendering on CI

- **What happened:** Migrated charts to use `showtext` + `sysfonts` for Playfair Display and Source Sans 3 fonts on headless CI. Charts rendered with fuzzy text that was also too small to read comfortably at browser zoom.
- **Why it failed:** showtext uses its own software rasterizer which produces softer output than the system FreeType renderer. Combined with 200 DPI and base_size 12, labels become unreadable.
- **Fix (not yet applied):** Switch to `ragg::agg_png` as the ggsave device (uses system FreeType with better hinting), bump DPI to 300, increase `theme_lailara` base_size to 14-15, increase all `geom_text` size params from 3.0-4.2 to 4.5-5.5. Also set `showtext_opts(dpi = 300)` to match.
- **Tags:** showtext, ragg, chart-quality, CI, fonts

### 2026-05-22 — replace_all on substring matches inside longer strings

- **What happened:** Used Edit tool's `replace_all` to rename `chargebacks_e` → `chargebacks_enriched`. The substring `chargebacks_e` also matched inside `read_p("chargebacks_enriched")`, producing `read_p("chargebacks_enrichednriched")`.
- **Why it failed:** `replace_all` does literal substring replacement across the entire file. When the old string is a prefix of a longer identifier or string literal, it matches both the intended target and the longer occurrence.
- **Fix:** Grep for the old string after a replace_all to verify no unintended matches. Or use a more specific old_string that includes surrounding context (e.g., the assignment operator or line structure) to avoid ambiguous matches.
- **Tags:** tooling, edit, rename, substring-match

### 2026-05-22 — Global `dev: "svglite"` in _quarto.yml breaks PDF rendering

- **What happened:** Set `dev: "svglite"` in `_quarto.yml` knitr opts_chunk to get crisp vector charts in HTML. PDF render immediately failed.
- **Why it failed:** Quarto's PDF pipeline needs `rsvg-convert` to convert SVG→PDF for LaTeX embedding. `rsvg-convert` is not installed on this system, and the R `rsvg` package is also not in the renv library.
- **Fix:** Removed `dev: "svglite"` from `_quarto.yml`. Instead, static chart images use a `chart()` R helper in report.qmd that returns `.svg` for HTML and `.png` for PDF. Added `fig.retina: 3` as the high-DPI PNG fallback for any inline chunks.
- **Tags:** quarto, svglite, pdf, rsvg-convert, chart-rendering

### 2026-05-22 — Static .svg paths in ![](…) break PDF render

- **What happened:** Replaced all 15 `![](chart.png)` references in report.qmd with `![](chart.svg)`. HTML rendered fine. PDF render failed with "Could not convert a SVG to a PDF for output."
- **Why it failed:** Same root cause — Quarto calls `rsvg-convert` for SVG→PDF conversion and it's not on PATH.
- **Fix:** Replaced static paths with inline R `chart(name)` calls that return the right extension per output format. Both formats now render from the same .qmd source.
- **Tags:** quarto, svg, pdf, image-paths, format-conditional

### 2026-05-20 — First Shiny deploy crashed: renv lockfile missing shiny

- **What happened:** Deployed `shiny/app.R` to shinyapps.io via `rsconnect::deployApp()`. The deploy bundled only 1 file and the app crashed immediately with "shiny package not found."
- **Why it failed:** The renv lockfile didn't include `shiny` or its transitive dependencies. `rsconnect` uses the lockfile to determine what to install on the server. The deploy warning "The following required packages are not installed: - shiny" was missed.
- **Fix:** Installed shiny + bslib + ggplot2 + dplyr + scales + htmltools + tibble into renv library, ran `renv::snapshot()`, redeployed. Always verify the lockfile includes the app's runtime dependencies before deploying.
- **Tags:** shiny, rsconnect, renv, deployment, shinyapps.io

### 2026-05-22 — PowerShell Set-Content corrupts R source files with BOM and smart quotes

- **What happened:** Used PowerShell `Set-Content -Encoding utf8` to fix a string in `R/00_theme.R`. The file became unparseable by R — `source()` threw "unexpected input" at line 1.
- **Why it failed:** PowerShell 5.1's `-Encoding utf8` adds a UTF-8 BOM (byte order mark) to the file start, and also introduced Unicode smart quotes (`"` `"`) where ASCII quotes (`"`) were needed. R's parser chokes on both the BOM and smart quotes.
- **Fix:** Use `[System.IO.File]::WriteAllText()` with `UTF8Encoding($false)` (no BOM) for byte-level writes. For quote corruption, use PowerShell string replacement: `$text.Replace([char]0x201C, '"').Replace([char]0x201D, '"')`. Better yet, use the Edit tool instead of PowerShell for R source file modifications.
- **Tags:** powershell, encoding, BOM, smart-quotes, R, windows

### 2026-05-22 — DQ score denominator masked all variance

- **What happened:** `checks_passed_6 / 8` in `R/02_build_frames.R:129` gave every SKU a score of 75.0 (6/8 × 100) with zero variance. This looked like a real finding — "uniform data quality" — and the entire narrative was written around it.
- **Why it failed:** The variable name `checks_passed_6` clearly says 6 checks, but the denominator was 8, left over from an earlier version that had 8 checks. All 6 current checks pass for every SKU, so the true score is 100% — the synthetic data has no completeness defects. The real failures (barcode check-digit validation) are not part of the 6-check score.
- **Lesson:** When a metric has zero variance, investigate whether the metric is broken before writing narrative around the uniformity. A variable named `X_6` divided by 8 is a code smell.
- **Tags:** data-quality, denominator-bug, zero-variance, misleading-metric

### 2026-06-03 — search_path used `marts` instead of `public_marts` for dbt schema

- **What happened:** Refactored `01_load_raw.R` to read from the dbt mart layer with `SET search_path TO marts, public`. R script failed: `relation "dim_products" does not exist`.
- **Why it failed:** The dbt profiles.yml sets `schema: public`, and the dbt_project.yml configures marts with `+schema: marts`. dbt concatenates these as `public_marts`, not `marts`. The actual Postgres schema is `public_marts`.
- **Fix:** Changed to `SET search_path TO public_marts, public`. When connecting to a dbt-managed database, always check the actual schema names in Postgres (or look at the dbt run output which prints them).
- **Tags:** dbt, postgres, search_path, schema, naming

### 2026-06-13 — Stale raw_tables.rds caused two pipeline runs with wrong data

- **What happened:** Refreshed SQLite from platform Postgres, then ran `run_all.R`. Pipeline skipped `01_load_raw.R` because `raw_tables.rds` already existed (from a prior session). Two full pipeline runs produced stale output before the issue was identified.
- **Why it failed:** `run_all.R` skip logic (lines 44-49) checks for `raw_tables.rds` and skips the Postgres/RDS load step when `DATABASE_URL` is unset. The cached file from May 22 was still present, so the freshly-exported SQLite was never read. This was already documented in HANDOFF.md but not checked before running.
- **Fix:** Deleted `output/frames/raw_tables.rds` manually, then re-ran. Third run produced correct figures ($693,209 vs stale $686,534). When refreshing upstream data, always delete `raw_tables.rds` before running the pipeline.
- **Tags:** pipeline, caching, raw_tables.rds, run_all, stale-data, skip-logic

### 2026-06-21 — scale_fill_manual mapped only 3 of 5 product lines

- **What happened:** Chart 7 (data debt by product line) had `scale_fill_manual` with only "Artisan Sauces", "Specialty Condiments", and "Pantry Staples" listed. The SVG rendered 5 bars with 2 in ggplot default grey (#7F7F7F).
- **Why it failed:** The `product_line_colors` vector in `00_theme.R` and the original chart code both only listed 3 product lines. Two categories ("Dried Goods", "Snack Bites") exist in the data but were never mapped. The code had been carried forward from an earlier dataset version.
- **Fix:** Queried actual data via `readRDS()` + `unique(d$product_line)` to discover all 5 values, then mapped all 5 in `scale_fill_manual`. Always verify categorical palette mappings against the actual data, not just the existing code.
- **Tags:** ggplot, scale_fill_manual, unmapped-categories, data-code-mismatch

### 2026-06-22 — Variable used before definition in Quarto setup chunk

- **What happened:** Changed growth formula at line 148 to use `n_retailers`, but `n_retailers` was defined at line 187. Render failed with "object 'n_retailers' not found."
- **Why it failed:** Quarto setup chunks execute top-to-bottom. Moving a formula to use a new variable without checking where that variable is defined creates a forward-reference error.
- **Fix:** Moved `n_retailers <- n_distinct(rrs$retailer)` up before line 148 and removed the duplicate at line 187. Lesson: when adding a dependency on an existing variable, grep for its definition line and verify the ordering.
- **Tags:** quarto, R, variable-ordering, setup-chunk, render-failure

### 2026-06-22 — PowerShell here-strings piped to Rscript fail with BOM encoding

- **What happened:** Used `@'...'@ | Rscript -` in PowerShell to pipe an R script. Rscript errored with "unexpected input" at line 1.
- **Why it failed:** PowerShell 5.1 here-strings piped via `|` add a UTF-8 BOM to the start of the stream. R's parser rejects the BOM as unexpected input. Same root cause as the earlier `Set-Content` BOM issue but triggered via pipe instead of file write.
- **Fix:** Write the R script to a temp `.R` file using the Write tool (which outputs clean UTF-8 without BOM), then run `Rscript tempfile.R`. Delete the temp file after. Never pipe PowerShell string content directly to Rscript.
- **Tags:** powershell, R, BOM, encoding, pipe, here-string, windows

### 2026-06-22 — Viewport-width breakout CSS pushes content off screen

- **What happened:** Applied `width: 95vw; max-width: 1400px; margin-left: calc(-50vw + 50%)` to both report.css and dashboard.css to make tables wider than their container. Tables overflowed the viewport on smaller screens.
- **Why it failed:** The 95vw + negative margin trick works on centered, unconstrained layouts. The dashboard's `#quarto-content` has its own padding and max-width, so the negative margin didn't center correctly — it pushed content past the right edge. On viewports close to 1400px, the max-width cap did nothing useful.
- **Fix:** Reverted entirely. Used `overflow-x: auto` on the wrapper + `fullWidth = TRUE` + `minWidth` columns instead. The table sizes itself to column content and scrolls horizontally when wider than the container.
- **Tags:** css, viewport-width, breakout, layout, reactable, dashboard

### 2026-06-22 — CSS specificity beats source order when both rules have !important

- **What happened:** dashboard.css had `.rt-table { min-width: 1500px !important }`. report.css had `.cell-output-display .reactable .rt-table { min-width: 1100px !important }`. Expected dashboard.css to win because it loads last. The 1100px rule won.
- **Why it failed:** When two rules both have `!important`, specificity breaks the tie — not source order. The report.css selector has 3 class selectors (0,3,0) vs dashboard.css's 1 class selector (0,1,0). Higher specificity wins regardless of load order.
- **Fix:** Added matching specificity selector in dashboard.css: `.cell-output-display .reactable .rt-table, .rt-table { ... }`. When fighting `!important` wars, always check the full selector specificity, not just which file loads last.
- **Tags:** css, specificity, important, load-order, reactable

### 2026-06-22 — overflow:hidden on .Reactable clips table expansion

- **What happened:** Set `min-width: 1500px` on `.rt-table` but the table stayed at container width (1282px). The wider content was invisible.
- **Why it failed:** Reactable's `.Reactable` wrapper has `overflow: hidden` by default (from reactable.css). The inner `.rt-table` can't expand past its parent's overflow boundary. The min-width is set but the content is clipped.
- **Fix:** Changed `.Reactable { overflow: visible !important }` and moved `overflow-x: auto` to the outer `.reactable` wrapper. The scroll container must be OUTSIDE the overflow-hidden boundary.
- **Tags:** css, overflow, reactable, clipping, min-width

### 2026-05-22 — Edit tool string-not-found after sequential edits to large file

- **What happened:** After several large edits to report.qmd in sequence, an Edit call failed because the target `old_string` no longer matched the file content. Prior edits had changed surrounding lines, shifting the context.
- **Why it failed:** The Edit tool requires an exact match. Long chains of edits to the same file accumulate drift between what the assistant remembers and what the file actually contains.
- **Fix:** Re-read the file with the Read tool to find the current text before attempting further edits. For large rewrites, periodic re-reads between edit batches prevent this.
- **Tags:** edit-tool, workflow, large-files, context-drift

### 2026-07-31 — Ad-hoc `Rscript --no-init-file` snippets segfault on this machine
- **What happened:** Quick verification snippets (`Rscript --no-init-file -e '...'` reading frames + dplyr) segfaulted intermittently (exit 139), even after `source("renv/activate.R")`. The full `run_all.R` (normal invocation) ran fine.
- **Why it failed:** `--no-init-file` skips `.Rprofile`, so renv doesn't activate cleanly; mixing the fallback user library with renv packages corrupted memory. Root cause upstream: `.Rprofile` had been deleted, so renv wasn't auto-activating at all.
- **Fix:** Restored `.Rprofile` (`source("renv/activate.R")`), ran the real pipeline with normal invocation, and verified results by grepping the *rendered* HTML/PDF and the live site instead of re-deriving in ad-hoc R.
- **Tags:** R, renv, rprofile, segfault, verification-strategy

### 2026-07-31 — `min-width:0` on main.content did not fix report horizontal scroll
- **What happened:** Hypothesized a CSS grid/flex min-content blowout and set `min-width:0` on `main.content`; overflow was unchanged. Reducing `main.content` max-width was also ignored.
- **Why it failed:** Width wasn't controlled by `main.content` at all — the Quarto `page-columns` grid sized the body-content track, and a wide kable table (`table.table`, nowrap) pushed the page. `report.css` forcing `max-width:1200 !important` fought the grid.
- **Fix:** Used Quarto's own `grid:` YAML (body/sidebar/margin widths), removed the conflicting CSS override, and made kable tables scroll within their column (`main.content table.table{display:block;overflow-x:auto}`). Verified no page scroll at 1280 & 1440 via live browser measurement.
- **Tags:** css, quarto, grid, layout, horizontal-scroll, wrong-hypothesis

### 2026-08-04 — Reported PDHA's drift blocker as PLAN.md from a grep, not the actual 84 Wegmans hits
- **What happened:** Told Shawn that PDHA #10's canonical-drift failure was `PLAN.md`'s "Cinderhaven Foods" (from a `git grep "Cinderhaven Foods"` that matched PLAN.md). Shawn's Step 1 instruction then targeted PLAN.md. The real failure was 84 "Wegmans" hits in the Northwind test fixture; PLAN.md was never the blocker — it's gitignored, and the drift gate scans only tracked files, so it never saw PLAN.md at all.
- **Why it failed:** Inferred the cause from a content grep instead of reading the gate's own failure log. The grep found a token that was present but wasn't what the gate flagged.
- **Fix:** Parsed the actual `gh run view --log-failed` output (the 84 Wegmans hits), corrected the report before acting. Lesson: read the failing check's log for the real cause — a grep for a token is not the gate's verdict.
- **Tags:** ci, canonical-drift, diagnosis, grep-vs-log, gitignore-blind-spot

### 2026-08-04 — Full-filesystem walk for the blind-spot scan timed out at 2 min
- **What happened:** First blind-spot scan `os.walk`'d every file in all 38 repos and timed out (renv/, data dumps, large trees).
- **Why it failed:** Walking + reading every file across 38 repos, including huge data/renv dirs, is O(everything).
- **Fix:** Switched to `git grep` (tracked files only) + a targeted check of gitignored docs — fast, and it exactly matches the drift gate's own scan model (tracked, ≤2 MB, minus excludes).
- **Tags:** performance, git-grep, blind-spot-scan, scoping

### 2026-12-06 — A follow-up commit pushed to a PR branch after the owner merged it missed main
- **What happened:** abd61e3 (country of origin) was pushed to `fix/retailer-labels-sources` and CI passed on PR 18, but Shawn had squash-merged PR 18 minutes earlier. The commit never reached main; it needed a cherry-pick to a new branch (PR 19).
- **Why it failed:** Pushed to the PR branch without checking the PR's state; `gh pr checks` still reports checks on a merged PR, so green CI looked like "on the PR".
- **Fix:** Before pushing a follow-up to an existing PR, run `gh pr view <n> --json state`; if MERGED, branch from origin/main and open a new PR.
- **Tags:** git, squash-merge, pr-state, follow-up-commit

### 2026-12-06 — A bash heredoc ate the backslash in an R regex; the first calculator smoke run failed
- **What happened:** `scripts/calculator_smoke.R` was written through a quoted heredoc via a tool layer and `"output\\$"` arrived as `"output\$"`; R rejected `\$` as an unrecognized escape.
- **Fix:** Use a character class (`output[$]`) instead of backslash escapes in regexes written through shells.
- **Tags:** heredoc, escaping, r, regex, ci


### 2026-12-06 — Main-branch render failed at "Set up Quarto" with a GitHub 403 on TinyTeX
- **What happened:** The post-merge render run on main failed fetching TinyTeX (HTTP 403); the same step had passed on the PR minutes earlier.
- **Why it failed:** Transient GitHub download refusal, not the change.
- **Fix:** Re-ran the failed job once; it deployed. Check that the failing step is setup, not pipeline, before touching code.
- **Tags:** ci, quarto, transient, deploy

### 2026-12-06 — `golden_normalize.py` crashed on the Windows console
- **What happened:** Running the golden normalizer locally raised a UnicodeEncodeError writing to the cp1252 console.
- **Fix:** Run with `PYTHONIOENCODING=utf-8`.
- **Tags:** windows, encoding, golden

### 2026-12-11 — First atomic-export test compared table sets including `sqlite_stat1`
- **What happened:** The success test asserted the swapped-in export's tables equal `EXPORTS`; ANALYZE adds `sqlite_stat1`, so it failed.
- **Fix:** The helper lists tables `NOT LIKE 'sqlite_%'`.
- **Tags:** sqlite, tests

### 2026-12-11 — test_canonical_regression.R cannot run without pipeline output
- **What happened:** `Rscript tests/test_canonical_regression.R` stops: `output/frames/sku_master_full.csv` does not exist in a fresh worktree. `tests/test_retailer_pnl_identity.R` and `scripts/check_partner_labels.py` likewise need `R/run_all.R` output.
- **Why:** these read built frames and rendered files; the batch rules forbid running the pipeline/render locally.
- **Fix:** none needed. The P&L identity test and the partner-label gate run in CI after the pipeline; `test_canonical_regression.R` is in no CI step. Locally, run all three only after `run_all.R`.
- **Tags:** tests, R, pipeline
