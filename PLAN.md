# Plan — Product Data Health Audit

## Tier: Medium

## Goal

Demonstrate how poor product data quality costs a CPG company real money — through chargebacks, delayed shelf placement, and lost distribution — using a synthetic but realistic dataset for the fictional Cinderhaven Provisions brand.

## Status: Active — 16-issue remediation

Live at https://audit.lailarallc.com/

## Current: Post-reseed audit remediation (2026-06-21)

16 issues across 9 artifacts. The Cinderhaven data reseed broke the narrative — data-driven values updated but hardcoded prose didn't, creating contradictions. Division of labor: Claude Code handles technical work, Claude Chat rewrites narrative prose.

### Decisions locked (session 2)

1. **OWS NA ≠ defect.** Removed from fix-time formula. NA = "field not populated," not "registration incomplete."
2. **19/50 missing case dims = real defect.** Kept in data and formula. Narrative must stop claiming completeness.
3. **CHP-DG-007 (Trail Mix Premium) is the showcase SKU** replacing CHP-AS-009.

### Done (sessions 1 + 2)

- [x] Fix revenue-at-risk table vectorization bug (report.qmd) — Issue 2
- [x] Fix chart 06 NA bar: include all 6 retailers in factor levels — Issue 3
- [x] Confirm SVGs are true vector (svglite), not rasterized — Issue 5 false alarm
- [x] Fix triage sort: chargeback-bearing SKUs first (report, tearsheet, dashboard, Excel) — Issue 12
- [x] Fix tearsheet cross-references: LaTeX minipages replace layout-ncol=3 — Issue 12
- [x] Fix landing page: calculator link → calculator.lailarallc.com — Issue 10
- [x] Fix landing page: add Excel workbook download card — Issue 15
- [x] Fix landing page: $25M → $34M, 52hrs → 15hrs — Issue 11
- [x] Fix report.qmd: calculator link → calculator.lailarallc.com — Issue 10
- [x] Update README: $25M → $34M
- [x] **Phase 2A:** Remove OWS from fix-time formula (02_build_frames, 04_hero_charts, 05_supporting_charts, report.qmd)
- [x] **Phase 2A:** Re-run pipeline — total_fix_hours = 15 (was 40)
- [x] **Phase 2A:** Update landing page 40hrs → 15hrs
- [x] **Phase 3:** Standardize all 19 chart widths to 10in
- [x] **Phase 3:** Create lailara.scss Quarto theme, apply to report + dashboard
- [x] **Phase 3:** Content width 1080px → 1200px
- [x] **Phase 3:** Verify tearsheet, companion PDFs, dashboard waterfall
- [x] **Phase 4:** Extract all 10 data tables + additional data points for Claude Chat

### Needs Claude Chat (narrative rewrite)

- [x] CHP-DG-007 showcase rewrite (replaces CHP-AS-009 sections) — Issue 1
- [x] Tearsheet "crown jewel" section rewrite — Issue 12
- [x] Rewrite 4 lines claiming case dims/OWS "all complete" (lines 547, 787, 814, 950) — Issue 8
- [x] Narrative logic errors around retailer pass rates — Issue 8 *(9 surgical edits applied, pipeline re-rendered twice, 3 methodology contradictions remain at lines 218/918/920)*

### Remaining technical (Claude Code, after Claude Chat delivers prose)

- [x] **Phase 5:** Integrate rewritten prose into report.qmd
- [x] **Phase 5b:** Re-run pipeline, verify rendered output *(clean render, 2 cycles)*
- [x] **Phase 5d:** Post-reseed narrative update — all 12 items from audit-reseed-rewrites.md applied, dynamic inline R where possible
- [x] **Phase 5e:** Resolve 36/37 chargeback month mismatch — dynamic `n_chargeback_months` (37 months)
- [x] **Phase 5f:** Add explicit observation period statement — dynamic `cb_start_date`/`cb_end_date`
- [x] **Phase 5c:** Fix methodology contradictions — rewrote readiness paragraph, consolidated three-tier language
- [x] **Phase 6:** Re-render all Quarto outputs, verified dynamic values, committed
- [x] Confirm calculator.lailarallc.com is live (Fly.io + Cloudflare CNAME) — Issue 10 *(HTTP 200 on 2026-12-11)*

## Arc: CEO/CFO-readiness pass (2026-07-31)

**Goal:** Make the audit exec-ready and its purpose graspable in ≤30 seconds. Fix every number a CFO could catch as inconsistent, and lead each surface with the bottom line.

**Why now:** User asked for an /improve + CE code review + UI review against a CEO/CFO lens. Reviews found the core money math sound and reconciling, but surfaced one metric bug, a cluster of stale hardcoded example figures (data reseeded, prose didn't follow), and a comprehension gap (landing + report bury the point).

**Tasks (all requested: items 1–8 + nice-to-haves) — ALL DONE, verified locally:**
- [x] #1 DQ score counts barcode validity (was: length) + methodology/tier prose dynamic (**fix both**). New dist: 33.3–100, 23 score 100 (was 66.7–100/29)
- [x] #2 Tearsheet CHP-DG-007 penalty → dynamic $27,067 (was stale $23,760)
- [x] #3 30-sec comprehension: landing stat tiles + tearsheet-first "Start here" + report Bottom-line block (verified desktop+mobile)
- [x] #4 Stale figures → dynamic: $47/mo section (was $56), top-5 42% (was 49%), fix-table now foots to 15 (was 14), "12 fail every retailer" (was "38 pass every"), $19.6M at-risk (was $18.9M)
- [x] #5 Retailer P&L annualizes chargebacks — %s now 0.36–0.81% (was ~1.6% overstated)
- [x] #6 Month labels → dynamic 37 across report + dashboard tables + chart alt
- [x] #7 README ($92,617, 1.3M rows, page count)
- [x] #8 Dashboard badge contrast 4.02→7.00:1 (#0c6552); report horizontal scroll fixed via Quarto grid + table scroll (clean at 1280 & 1440)
- [x] Nice-to-haves: $34M→$33.4M everywhere (Postgres truth), config.yml $25M→$33.4M, removed stray junk + internal-notes file, restored .Rprofile, added review.yaml

**Out of scope (deferred):** Design-system border-radius/drop-shadow warnings on bundled reactable/theme (cosmetic, bundled defaults); dead `mean_dq_*` vars; deeper report length/structure rework.

**Definition of done:** Full pipeline re-runs clean; every reader-facing figure reconciles to Postgres truth across landing/report/tearsheet/dashboard/README; fix-table foots to the stated total; landing + report + tearsheet each state the bottom line within the first screen; dashboard tables pass AA contrast; no page-level horizontal scroll. Local changes only — not pushed.

## Arc: Improvement pass — export safety and refresh docs (2026-12-11)

**Goal:** Improvement pass: make the Postgres-to-SQLite export safe to fail, and make the README refresh steps match what run_all.R does.

**Why this arc, why now:** Scheduled review, overdue since 2026-10-29. No owner interview (batch run). Open items: HANDOFF next-steps (all done: PRs #20 and #21 merged), PLAN calculator check, 2026-07-31 deferrals. Audit found: export_from_postgres.py moved the good export to .bak before writing, so a mid-export failure left a half-written file where 01_load_raw.R reads; README said run_all.R picks up a fresh export, but it skips the load while raw_tables.rds exists (FAILURES 2026-06-13). gitleaks: 0 real secrets.

**Tasks:**
- [x] Export writes `<name>.partial.db` and swaps it in only when complete; Postgres always closed; stale WAL sidecars move with the backup (tests/test_export_atomic.py, 5 tests)
- [x] README refresh steps delete the cache only after a successful export (chained with &&), with `git restore` noted
- [x] Close the calculator-live item (HTTP 200)
- [x] 2026-12-12 #91: PLAN.md tracked
- [x] 2026-12-12 #92: export tests in client-mode CI (psycopg2-binary==2.9.13)
- [x] 2026-12-12 #93: export docs and presence check use PGPASSWORD / pgpass
- [x] 2026-12-12 #94: R load-path guard against local tunnel ports
- [x] 2026-12-12 #95: run_all.R prefers a newer SQLite export over the cached RDS

**Out of scope:** (2026-12-12: the run_all.R, CI, POSTGRES_PASSWORD and R-guard items below were done as #92-95) dead `mean_dq_*` vars (needs an R render to verify; renders are off-limits in this batch); run_all.R auto-preferring a fresh SQLite export (would change which data local runs use; owner call); wiring test_export_atomic.py into CI (needs psycopg2-binary in the client-mode job); POSTGRES_PASSWORD not passed by the export (credential path; owner); prod guard on the R load path (CI connects with the DATABASE_URL secret; owner); docs/process FSMA wording (left by owner's choice 2026-12-06).

**Definition of done:** `python -m pytest tests -q` passes with the 5 new export tests; the failure test fails on the old export code; README refresh block uses && and the drift gate is clean; branch `claude/improve-2026-12-11` holds one commit per concern, not pushed.

## Completed (prior sessions)

- [x] Postgres → RDS data pipeline with offline/CI support
- [x] 15 analytical frames built from raw tables
- [x] 21 charts (PNG + SVG + interactive HTML)
- [x] Narrative report (report.qmd) — HTML + PDF
- [x] Executive tearsheet (PDF)
- [x] Interactive dashboard (HTML)
- [x] Compliance timeline + scorecard (PDF)
- [x] Excel workbook (7 tabs)
- [x] Shiny calculator deployed to Fly.io
- [x] GitHub Pages deployment via CI
- [x] Lailara design system applied to all charts
- [x] /improve audit — all 12 items resolved
- [x] Dependency audit — all packages current, no CVEs
- [x] Refactored pipeline to consume dbt mart layer

## Improvement History

### 2026-07-31 — Improvement pass (CEO/CFO-readiness)
- **Trigger:** User-initiated — /improve + CE code review + UI review against a CEO/CFO lens ("ready for a CEO/CFO, purpose clear in ≤30s").
- **What was reviewed:** R pipeline calculations (2 correctness agents), cross-surface number consistency, automated UI review (ui-review-skill), plus manual comprehension review of landing/report/tearsheet.
- **Key finding:** Core money math sound and reconciles to the penny ($33.4M rev, $144.7K/$92.6K chargebacks, 15h fix, barcode counts, readiness rates). But one metric bug (DQ score ignored barcode validity), a cluster of stale hardcoded example figures (data reseeded, prose didn't follow), and a comprehension gap (entry surfaces buried the point).
- **What was fixed:** All 8 items + all nice-to-haves (see arc above). DQ metric now counts barcode validity; tearsheet/report reconcile on DG-007 ($27,067) and DQ (33.3–100); P&L annualized; fix-table foots to 15; 30-sec BLUF on landing (stat tiles) + report; every figure aligned to Postgres truth; dashboard AA contrast; report horizontal scroll fixed; housekeeping.
- **Verified:** Full pipeline re-runs clean (exit 0); rendered HTML/PDF greps confirm new figures present and stale figures gone; landing checked desktop+mobile; dashboard badges 7.00:1; report no horizontal scroll at 1280 & 1440.
- **Deferred:** Bundled-theme cosmetic warnings (border-radius/drop-shadow on reactable); dead `mean_dq_*` vars.
- **Not pushed** — local changes only; deploy is via CI on push (user's call).
- **Next review:** 2026-10-29 (project is stable/published; ~90-day cadence).

### 2026-12-11 — Improvement pass
- **Trigger:** Scheduled review (overdue since 2026-10-29), batch /improve run, no owner interview.
- **What was reviewed:** workflow files, Python scripts and tests, README, CI workflows, git history (gitleaks), R pipeline source (not run: no renders in this batch), ce-code-review (6 lenses).
- **What was fixed:** atomic SQLite export + 5 tests; README refresh steps (cache deleted only after a successful export); calculator-live item closed.
- **Deferred:** see the 2026-12-11 arc's Out of scope (CI wiring of the new test, R-path prod guard, POSTGRES_PASSWORD, run_all.R skip logic, `mean_dq_*`).
- **Note:** PLAN.md was gitignored (.gitignore:92) when this entry was written; un-ignored and committed 2026-12-12 (NEEDS-YOU #61/#91).
- **Next review:** 2027-01-08 (active: commits within the last 2 weeks; 4-week cadence).
