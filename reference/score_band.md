# Score band from the standard error of measurement

The range in which a person's true score is likely to lie, given their
observed total score: `score +/- z * SEM`.

## Usage

``` r
score_band(x, score, conf = 0.95)
```

## Arguments

- x:

  a `ctt_reliability` object from
  [`ctt_reliability()`](https://www.okanbulut.com/mirtverse/reference/ctt_reliability.md).

- score:

  one or more observed total scores.

- conf:

  confidence level, for example 0.68 (one SEM) or 0.95.

## Value

A tibble with `score`, `lower` and `upper`.

## Examples

``` r
rel <- ctt_reliability(Science)
score_band(rel, c(10, 12))
#> # A tibble: 2 × 3
#>   score lower upper
#>   <dbl> <dbl> <dbl>
#> 1    10  7.51  12.5
#> 2    12  9.51  14.5
```
