# Spearman-Brown prophecy curve

Predicted reliability as the test gets shorter or longer, with the
current test and an optional target marked.

## Usage

``` r
gg_prophecy(rel, items, target = NULL, max_items = 3 * items)
```

## Arguments

- rel:

  the current reliability.

- items:

  the current number of items.

- target:

  optional target reliability to mark.

- max_items:

  longest test to draw. Defaults to three times `items`.

## Value

A ggplot object.

## Examples

``` r
gg_prophecy(0.87, items = 16, target = 0.90)
```
