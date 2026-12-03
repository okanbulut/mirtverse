# Split-half reliability

Splits the items into two halves, correlates the half scores and steps
the correlation up to the full test length with the Spearman-Brown
formula. `"odd-even"` puts items 1, 3, 5, ... in one half;
`"first-last"` puts the first half of the items in one half; `"random"`
draws a random split; `"all"` looks at every possible split (or 10,000
random ones for long tests) with
[`psych::splitHalf()`](https://rdrr.io/pkg/psych/man/splitHalf.html) and
reports their spread.

## Usage

``` r
split_half(x, type = c("odd-even", "first-last", "random", "all"), seed = NULL)
```

## Arguments

- x:

  a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object or a data frame of item responses.

- type:

  how to split the items; see Details.

- seed:

  optional random seed for `type = "random"` and `"all"`.

## Value

An object of class `ctt_split`: A list with `type`, `r` (the correlation
between the half scores), `reliability` (Spearman-Brown corrected),
`halves` (the item names in each half) and, for `type = "all"`, `all`
(the corrected split-half of every split tried) with `min`, `max` and
`mean`.

## Examples

``` r
split_half(Science)
#> Split-half reliability (odd-even split, 4 items, 392 complete cases)
#> Half 1: Comfort, Future 
#> Half 2: Work, Benefit 
#> Correlation between halves: 0.500
#> Corrected with Spearman-Brown: 0.666
split_half(Science, "all")
#> Split-half reliability over 6 splits of 4 items
#> Mean 0.603, lowest 0.501, highest 0.657
```
