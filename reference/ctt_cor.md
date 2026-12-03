# Correlations between items

Pearson correlations treat item scores as interval data. Tetrachoric
(for 0/1 items) and polychoric (for ordered categories) correlations
estimate the correlation between the continuous traits assumed to lie
behind the answers, which is usually higher and a better input for
factor analysis.

## Usage

``` r
ctt_cor(
  x,
  method = c("auto", "pearson", "spearman", "polychoric", "tetrachoric")
)
```

## Arguments

- x:

  a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object or a data frame of item responses.

- method:

  `"auto"` (tetrachoric for 0/1 items, polychoric for up to 10 ordered
  categories, Pearson otherwise), `"pearson"`, `"spearman"`,
  `"polychoric"` or `"tetrachoric"`.

## Value

An object of class `ctt_cor`: A list with `matrix` (the correlation
matrix), `method`, `smoothed` (`TRUE` when the matrix had to be smoothed
to be positive definite) and `negative` (a tibble of item pairs with a
negative correlation, a sign of reverse-worded items).

## Examples

``` r
ctt_cor(Science)
#> Polychoric correlations between 4 items
#> 
#>         Comfort Work Future Benefit
#> Comfort    1.00 0.20   0.35    0.41
#> Work       0.20 1.00   0.48    0.21
#> Future     0.35 0.48   1.00    0.38
#> Benefit    0.41 0.21   0.38    1.00
```
