# Empty rating form for a standard-setting panel

Makes the form panelists fill in for
[`set_standards()`](https://www.okanbulut.com/mirtverse/reference/set_standards.md):
One row per panelist, cut and item for the Angoff methods, or per
panelist and cut for the Bookmark method, with an empty `rating` or
`page` column. The Angoff form also has a `pass_rate` column for the
Beuk compromise: Each panelist writes the expected pass rate on one of
their rows for each cut (or leaves it empty). Write it to a spreadsheet
with [`utils::write.csv()`](https://rdrr.io/r/utils/write.table.html),
fill it in, and read it back.

## Usage

``` r
rating_sheet(
  p,
  panelists,
  method = c("angoff", "bookmark"),
  labels = c("Fail", "Pass"),
  tables = NULL,
  form = NULL
)
```

## Arguments

- p:

  a calibrated pipeline.

- panelists:

  number of panelists, or their names.

- method:

  `"angoff"` (also for modified Angoff and Yes/No) or `"bookmark"`.

- labels:

  names of the categories, one more than the number of cuts; the form
  has one block of rows for each cut.

- tables:

  optional table (small group) of each panelist.

- form:

  optional fixed form number from
  [`assemble_forms()`](https://www.okanbulut.com/mirtverse/reference/assemble_forms.md).

## Value

A data frame.

## Examples

``` r
# \donttest{
p <- calibrate(add_responses(mv_pipeline(), Science), model = "graded")
#> Warning: Calibration is running with 1 review open flag(s) from earlier stages:
#>   #1 [review] sparse_category: Comfort (category 1: n = 5)
#> Flags only warn because strict = FALSE. See flags(p).
head(rating_sheet(p, panelists = c("Ana", "Ben", "Chen")))
#>   panelist  cut    item max_score rating pass_rate
#> 1      Ana Pass Comfort         3     NA        NA
#> 2      Ana Pass    Work         3     NA        NA
#> 3      Ana Pass  Future         3     NA        NA
#> 4      Ana Pass Benefit         3     NA        NA
#> 5      Ben Pass Comfort         3     NA        NA
#> 6      Ben Pass    Work         3     NA        NA
rating_sheet(p, panelists = 3, method = "bookmark")
#>   panelist  cut page
#> 1        1 Pass   NA
#> 2        2 Pass   NA
#> 3        3 Pass   NA
# }
```
