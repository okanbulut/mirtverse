# Difficulty and discrimination plot

Items sorted from easiest to hardest, with a bar for difficulty and a
bar for discrimination (item-rest correlation or upper-lower index). The
dashed line marks the flag level from
[`ctt_items()`](https://www.okanbulut.com/mirtverse/reference/ctt_items.md).

## Usage

``` r
gg_dd(x, discrim = c("rir", "rit", "uli"))
```

## Arguments

- x:

  a
  [`ctt_items()`](https://www.okanbulut.com/mirtverse/reference/ctt_items.md)
  object, a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object or a data frame of item responses.

- discrim:

  `"rir"` (item-rest correlation), `"rit"` (item-total) or `"uli"`
  (upper-lower index).

## Value

A ggplot object.

## Examples

``` r
gg_dd(Science)
```
