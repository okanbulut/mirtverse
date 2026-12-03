# Scale score against a criterion

Scale score against a criterion

## Usage

``` r
gg_validity(x, criterion = NULL, type = c("scatter", "ivi"))
```

## Arguments

- x:

  a
  [`ctt_validity()`](https://www.okanbulut.com/mirtverse/reference/ctt_validity.md)
  object.

- criterion:

  the criterion to plot. Defaults to the first.

- type:

  `"scatter"` (score against the criterion, with a regression line) or
  `"ivi"` (item validity index of each item for the criterion).

## Value

A ggplot object.

## Examples

``` r
set.seed(1)
d <- Science
d$criterion <- rowSums(Science) + rnorm(nrow(Science), 0, 3)
v <- ctt_validity(ctt_data(d, criteria = "criterion"))
gg_validity(v)

gg_validity(v, type = "ivi")
```
