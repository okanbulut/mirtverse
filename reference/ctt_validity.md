# Criterion-related validity

Correlates the total (or mean) score with each criterion, with a
confidence interval, and, when the reliabilities are known, corrects the
correlations for attenuation: The observed correlation divided by the
square root of the product of the two reliabilities, which is the
correlation the scores would have if both were measured without error.
The item validity index of each item is its standard deviation times its
correlation with the criterion: Items with a higher index add more to
the score's validity.

## Usage

``` r
ctt_validity(
  x,
  criteria = NULL,
  score = c("sum", "mean"),
  rel_scale = NULL,
  rel_criteria = NULL,
  conf = 0.95
)
```

## Arguments

- x:

  a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object with criteria.

- criteria:

  criterion columns to use. Defaults to all criteria in `x`.

- score:

  `"sum"` or `"mean"` of the items.

- rel_scale:

  reliability of the scale. Defaults to coefficient alpha.

- rel_criteria:

  optional reliabilities of the criteria, one per criterion, for the
  correction for attenuation.

- conf:

  confidence level.

## Value

An object of class `ctt_validity` with `table` (a tibble: `criterion`,
`n`, `r`, `lower`, `upper`, `p.value`, `corrected`), `ivi` (a tibble:
`item`, `criterion`, `r`, `ivi`), `score` and `rel_scale`.

## Examples

``` r
set.seed(1)
d <- Science
d$criterion <- rowSums(Science) + rnorm(nrow(Science), 0, 3)
v <- ctt_validity(ctt_data(d, criteria = "criterion"))
v
#> Criterion-related validity of the sum score (scale reliability 0.598)
#> 
#>  criterion   n     r lower upper p.value
#>  criterion 392 0.593 0.525 0.654  < .001
```
