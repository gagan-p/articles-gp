# Rewrites diagram fences in a pandoc-produced qmd into executable cells.
# Used by .github/workflows/org-to-qmd.yml and
# articles_original_org/test_dir/test_org_pipeline.sh. Keep them in sync
# by changing only this file.
#
#   pikchr, pic  -> R chunk calling pikchr()           (inline SVG)
#   d2           -> R chunk calling the d2 command     (inline SVG)
#   ojs          -> {ojs} cell, wrapped in a block     (runs in browser)

function wrap_ojs(  i, l, first) {
  for (i = 1; i <= nb; i++) if (body[i] ~ /^\/\/\|/) print body[i]
  first = ""
  for (i = 1; i <= nb && first == ""; i++)
    if (body[i] !~ /^\/\/\|/ && body[i] !~ /^[ \t]*$/) first = body[i]
  if (first == "{") {
    for (i = 1; i <= nb; i++) if (body[i] !~ /^\/\/\|/) print body[i]
    return
  }
  print "{"
  for (i = 1; i <= nb; i++) {
    l = body[i]
    if (l ~ /^\/\/\|/) continue
    if (l ~ /^[A-Za-z_][A-Za-z0-9_]* = /) l = "const " l
    else if (l ~ /^Plot\./) l = "return " l
    else if (l ~ /^\]$/) l = "];"
    print l
  }
  print "}"
}

/^``` *(\{.*\.(pikchr|pic)\}|(pikchr|pic)|\{(pikchr|pic)\})$/ {
  print "```{r}"; print "#| echo: false"; print "library(pikchr)"; print "pikchr(r\"---("
  inblk = 1; next
}
inblk && /^```$/ { print ")---\")"; print "```"; inblk = 0; next }

/^``` *(\{.*\.d2\}|d2|\{d2\})$/ {
  print "```{r}"; print "#| echo: false"; print "#| results: asis"; print "src <- r\"---("
  ind2 = 1; next
}
ind2 && /^```$/ {
  print ")---\""
  print "f <- tempfile(fileext = \".d2\"); writeLines(src, f)"
  print "out <- tempfile(fileext = \".svg\")"
  print "system2(\"d2\", c(f, out))"
  print "cat(paste(readLines(out), collapse = \"\"))"
  print "```"
  ind2 = 0; next
}
ind2 { print; next }

/^```\{ojs\}$/ { print; print "//| echo: false"; inojs = 1; nb = 0; next }
inojs && /^```$/ { inojs = 0; wrap_ojs(); print; next }
inojs { body[++nb] = $0; next }

{ print }
