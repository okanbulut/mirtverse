# Classical item analysis

For every item: Its difficulty, its discrimination (item-total and
item-rest correlations, and the upper-lower index), and coefficient
alpha with the item dropped. With an answer key, also the distractor
analysis: The share of each score group choosing each option.

## Usage

``` r
ctt_items(x, flag = 0.2, prop = 0.27, groups = 3)
```

## Arguments

- x:

  a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object or a data frame of item responses.

- flag:

  items whose item-rest correlation is below this value are flagged.
  Many authors use 0.20.

- prop:

  share of people in the upper and lower groups for the ULI; 0.27 is the
  classical choice.

- groups:

  number of total-score groups for the distractor analysis.

## Value

An object of class `ctt_items` with `table` (a tibble: `item`, `n`,
`mean`, `sd`, `difficulty`, `rit`, `rir`, `uli`, `alpha_if_dropped`,
`flag`), `distractors` (a tibble, or `NULL` without a key), `alpha` and
`flag`.

## Details

Difficulty is the proportion correct for 0/1 items and the mean score on
a 0 to 1 scale, `(mean - min) / (max - min)`, for polytomous items. The
upper-lower index (ULI) is the difference in that difficulty between the
top and bottom `prop` of people by total score. The item-rest
correlation (RIR) correlates the item with the total of the other items,
so the item is not correlated with itself.

## Examples

``` r
ctt_items(Science)
#> Classical item analysis: 4 items, 392 complete cases, alpha = 0.598
#> Flag: item-rest correlation below 0.2
#> 
#>     item   n  mean    sd difficulty   rit   rir   uli alpha_if_dropped flag
#>  Comfort 392 3.120 0.588      0.707 0.596 0.352 0.262            0.552     
#>     Work 392 2.722 0.807      0.574 0.666 0.332 0.412            0.567     
#>   Future 392 2.990 0.757      0.663 0.748 0.488 0.444            0.437     
#>  Benefit 392 2.837 0.802      0.612 0.684 0.363 0.438            0.541     
```
