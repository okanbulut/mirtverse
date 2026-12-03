# HTML report of a classical test theory analysis

Writes one self-contained HTML page with the whole classical analysis of
a test: Descriptives and response plots, the correlation heat map, item
analysis, reliability, split-half reliability and the Spearman-Brown
curve, criterion validity (when `x` has criteria) and DIF (when `dif` is
given), each with its plain-language interpretation.
[`launch_ctt()`](https://www.okanbulut.com/mirtverse/reference/launch_ctt.md)
uses it for its report download.

## Usage

``` r
ctt_report(
  x,
  file = "ctt-report.html",
  title = "Classical test theory report",
  rel_criteria = NULL,
  dif = NULL,
  code = NULL,
  open = interactive() && !isTRUE(getOption("mirtverse.dry_run"))
)
```

## Arguments

- x:

  a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object.

- file:

  the HTML file to write.

- title:

  the report title.

- rel_criteria:

  optional reliabilities of the criteria, passed to
  [`ctt_validity()`](https://www.okanbulut.com/mirtverse/reference/ctt_validity.md).

- dif:

  optional
  [`ctt_dif()`](https://www.okanbulut.com/mirtverse/reference/ctt_dif.md)
  result to include.

- code:

  optional R code to show in the Reproducibility section. Defaults to
  the code that reproduces the report.

- open:

  open the report in a browser when it is written.

## Value

The path to the report, invisibly.

## Examples

``` r
x <- ctt_data(nfc, items = sprintf("nfc%02d", 1:16), reverse = nfc_key,
              criteria = c("action_orientation", "effortful_control", "self_control"))
# \donttest{
f <- ctt_report(x, tempfile(fileext = ".html"), open = FALSE)
# }
```
