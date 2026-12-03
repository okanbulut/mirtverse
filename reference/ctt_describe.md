# Descriptive statistics for items and other variables

Means, standard deviations, ranges, skewness and kurtosis for every item
and every criterion variable, and the share of people choosing each
response option of each item.

## Usage

``` r
ctt_describe(x)
```

## Arguments

- x:

  a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object or a data frame of item responses.

## Value

An object of class `ctt_describe` with `items` and `criteria` (tibbles
from [`psych::describe()`](https://rdrr.io/pkg/psych/man/describe.html)
plus the share missing) and `freq` (a long tibble: `item`, `response`,
`n`, `prop`).

## Examples

``` r
ctt_describe(Science)
#> Items
#>  variable   n missing mean   sd median min max  skew kurtosis
#>   Comfort 392       0 3.12 0.59      3   1   4 -0.41     1.36
#>      Work 392       0 2.72 0.81      3   1   4 -0.42    -0.21
#>    Future 392       0 2.99 0.76      3   1   4 -0.48     0.02
#>   Benefit 392       0 2.84 0.80      3   1   4 -0.32    -0.34
```
