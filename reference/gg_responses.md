# Response distribution of each item

One stacked bar per item showing the share of people choosing each
response option (or score).

## Usage

``` r
gg_responses(x)
```

## Arguments

- x:

  a
  [`ctt_describe()`](https://www.okanbulut.com/mirtverse/reference/ctt_describe.md)
  object, a
  [`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
  object or a data frame of item responses.

## Value

A ggplot object.

## Examples

``` r
gg_responses(Science)
```
