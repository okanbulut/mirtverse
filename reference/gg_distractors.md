# Distractor analysis plot

For a multiple-choice item, the share of each total-score group (lower,
middle, upper) choosing each option. The correct option should rise from
the lower to the upper group; good distractors fall.

## Usage

``` r
gg_distractors(x, item = NULL)
```

## Arguments

- x:

  a
  [`ctt_items()`](https://www.okanbulut.com/mirtverse/reference/ctt_items.md)
  object computed from data with an answer key.

- item:

  the item to plot, by name. Defaults to the first item.

## Value

A ggplot object.

## Examples

``` r
key <- c(1, 4, 5, 2, 3, 1, 2, 1, 3, 1, 2, 4, 2, 1, 5, 3, 4, 4, 1, 4, 3, 3, 4,
         1, 3, 5, 1, 3, 1, 5, 4, 5)
it <- ctt_items(ctt_data(SAT12, key = key, missing = 8))
gg_distractors(it, "Item.1")
```
