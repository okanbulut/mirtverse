# Reliability coefficients from classical test theory

Internal consistency of the total score: Coefficient alpha with a
confidence interval (Feldt, Woodruff and Salih, 1987), KR-20 and KR-21
for 0/1 items, Guttman's lambda 2 and lambda 6, omega total from a
one-factor model, and the standard error of measurement (SEM) of the
total score. People with any missing item response are left out.

## Usage

``` r
ctt_reliability(x, conf = 0.95)
```

## Arguments

- x:

  a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object or a data frame of item responses.

- conf:

  confidence level for alpha's interval.

## Value

An object of class `ctt_reliability` with `table` (a tibble:
`coefficient`, `estimate`, `lower`, `upper`), `alpha`, `sem`, `sd`,
`mean`, `n` and `k`.

## Examples

``` r
ctt_reliability(Science)
#> Reliability of the total score: 4 items, 392 complete cases
#> 
#>               coefficient estimate lower upper
#>         Coefficient alpha    0.598 0.529 0.659
#>          Guttman lambda 2    0.608    NA    NA
#>          Guttman lambda 6    0.549    NA    NA
#>  Omega total (one factor)    0.611    NA    NA
#> 
#> Total score: Mean 11.67, SD 2.00, SEM 1.27 (based on alpha)
```
