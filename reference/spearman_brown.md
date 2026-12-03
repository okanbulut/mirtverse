# Spearman-Brown prophecy formula

Predicts the reliability of a test made `k` times as long (or short)
with items like the current ones, or the length needed to reach a
`target` reliability.

## Usage

``` r
spearman_brown(rel, k = NULL, target = NULL, items = NULL)
```

## Arguments

- rel:

  the current reliability.

- k:

  length factor(s): 2 doubles the test, 0.5 halves it.

- target:

  target reliability (instead of `k`).

- items:

  optional current number of items, to report lengths in items.

## Value

A tibble with `k` (the length factor), `reliability` and, when `items`
is given, `items` (the new number of items, rounded up when a target is
given).

## Examples

``` r
spearman_brown(0.87, k = 0.5, items = 16)       # half as many items
#> # A tibble: 1 × 3
#>       k reliability items
#>   <dbl>       <dbl> <dbl>
#> 1   0.5       0.770     8
spearman_brown(0.87, target = 0.90, items = 16) # items needed for .90
#> # A tibble: 1 × 3
#>       k reliability items
#>   <dbl>       <dbl> <dbl>
#> 1  1.34         0.9    22
```
