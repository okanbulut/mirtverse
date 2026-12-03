# DIF with Mantel-Haenszel and logistic regression

Checks whether people from two groups with the same total score have the
same chance of answering an item correctly (or the same expected score).
Two classic methods, both matching people on the observed total score:

## Usage

``` r
ctt_dif(
  x,
  group = NULL,
  focal = NULL,
  method = c("MH", "logistic"),
  purify = FALSE,
  alpha = 0.05,
  p_adjust = "none"
)
```

## Arguments

- x:

  a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object with a group column, or a data frame of item responses (then
  give `group` as a vector).

- group:

  the group variable: The name of a group column in `x`, or a vector
  with one value per person. Defaults to the first group column.

- focal:

  the focal group. Defaults to the second group in sorted order; the
  other group is the reference group.

- method:

  `"MH"` or `"logistic"`.

- purify:

  logical; purify the matching score (see Details).

- alpha:

  significance level.

- p_adjust:

  p-value adjustment for multiple items, passed to
  [`stats::p.adjust()`](https://rdrr.io/r/stats/p.adjust.html)
  (`"none"`, `"holm"`, `"BH"`, ...).

## Value

An object of class `ctt_dif` with `table` (a tibble with one row per
item; for MH: `item`, `alpha_mh`, `delta`, `X2`, `p.value`,
`p.adjusted`, `ets`, `flag`; for logistic: `item`, `X2`, `p.value`,
`p.adjusted`, `p.uniform`, `p.nonuniform`, `delta_r2`, `zt`, `jg`,
`flag`), `method`, `reference`, `focal`, `alpha`, `purified` and the
data used.

## Details

- **Mantel-Haenszel** (`method = "MH"`, 0/1 items): A 2 x 2 table of
  group by correct/incorrect at each total score, combined into the
  common odds ratio `alpha_MH` and the chi-square test with continuity
  correction. The ETS delta is `-2.35 * log(alpha_MH)`; negative values
  mean the item is harder for the focal group. ETS classes: A
  (negligible) when \|delta\| \< 1 or the test is not significant, C
  (large) when \|delta\| \>= 1.5 and the test is significant, B
  (moderate) otherwise. (The full ETS rule tests \|delta\| against 1 for
  class C; this simpler version is common in teaching.)

- **Logistic regression** (`method = "logistic"`, 0/1 or ordered items):
  Compares three models for the item, `score`, `score + group` and
  `score * group`. The two-degree-of-freedom likelihood-ratio test
  checks for any DIF; its two parts separate uniform DIF (the group
  term) from non-uniform DIF (the interaction). The effect size is the
  change in Nagelkerke R-squared, classified by Zumbo and Thomas (A \<
  .13, B \< .26, C otherwise) and by Jodoin and Gierl (A \< .035, B \<
  .07, C otherwise). Ordered items use a proportional-odds model
  ([`MASS::polr()`](https://rdrr.io/pkg/MASS/man/polr.html)).

With `purify = TRUE`, items flagged in one round are left out of the
matching score of the other items in the next round, until the flags no
longer change.

## Examples

``` r
set.seed(2)
n <- 600
grp <- rep(c("ref", "foc"), each = n / 2)
theta <- rnorm(n)
b <- seq(-1.5, 1.5, length.out = 12)
b_foc <- b; b_foc[3] <- b_foc[3] + 1          # item 3 harder for the focal group
p <- sapply(1:12, function(j) plogis(theta - ifelse(grp == "foc", b_foc[j], b[j])))
resp <- as.data.frame((matrix(runif(n * 12), n) < p) * 1)
ctt_dif(resp, group = grp, focal = "foc")
#> DIF (Mantel-Haenszel): ref (reference, n = 300) vs foc (focal, n = 300), 12 items
#> Matched on the total score; p < 0.05 flags DIF
#> 
#>  item alpha_mh  delta     X2 p.value p.adjusted ets flag
#>    V1    0.819  0.469  0.591    .442       .442   A     
#>    V2    0.852  0.377  0.352    .553       .553   A     
#>    V3    3.554 -2.980 37.825  < .001     < .001   C  DIF
#>    V4    0.959  0.098  0.009    .925       .925   A     
#>    V5    0.764  0.632  1.612    .204       .204   A     
#>    V6    1.162 -0.353  0.484    .487       .487   A     
#>    V7    0.870  0.328  0.391    .532       .532   A     
#>    V8    0.529  1.495 10.605    .001       .001   B  DIF
#>    V9    0.948  0.126  0.028    .868       .868   A     
#>   V10    1.111 -0.246  0.187    .665       .665   A     
#>   V11    1.113 -0.252  0.154    .695       .695   A     
#>   V12    0.809  0.499  0.741    .389       .389   A     
```
