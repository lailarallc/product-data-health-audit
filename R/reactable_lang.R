# reactable_lang.R: one pager language for every reactable table on the site.
#
# reactable's default pager text joins the row range with an en dash.
# Site copy reads "to" for ranges, so every table pager
# reads "1 to 15 of 50 rows". reactable() reads this option as its default
# `language`, so any table built after this file is sourced picks it up.
# report.qmd and dashboard.qmd source this in their setup chunk.

options(reactable.language = reactable::reactableLang(
  pageInfo = "{rowStart} to {rowEnd} of {rows} rows"
))
