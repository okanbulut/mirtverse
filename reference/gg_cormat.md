# Correlation heat map

The lower triangle of an item correlation matrix: Blue for positive and
red for negative correlations, with the values printed in each cell.

## Usage

``` r
gg_cormat(x, labels = TRUE)
```

## Arguments

- x:

  a
  [`ctt_cor()`](https://www.okanbulut.com/mirtverse/reference/ctt_cor.md)
  object, a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object or a data frame of item responses.

- labels:

  logical; print the correlations in the cells.

## Value

A ggplot object.

## Examples

``` r
gg_cormat(Science)
```
