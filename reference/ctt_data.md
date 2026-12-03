# Prepare data for a classical test theory analysis

Collects everything the other `ctt_*()` functions need in one object:
The item responses (scored with an answer key and reverse-keyed where
needed), and optional criterion and group variables. Every `ctt_*()`
function also accepts a plain data frame of item responses and calls
`ctt_data()` on it.

## Usage

``` r
ctt_data(
  data,
  items = NULL,
  key = NULL,
  reverse = NULL,
  min = NULL,
  max = NULL,
  criteria = NULL,
  groups = NULL,
  id = NULL,
  missing = NULL
)
```

## Arguments

- data:

  a data frame with one row per person.

- items:

  the item columns, as names or positions. Defaults to every column that
  is not named in `criteria`, `groups` or `id` and that looks like an
  item (whole numbers with at most 10 distinct values).

- key:

  optional answer key for multiple-choice items: One correct option per
  item. The items are then scored 0/1 and the raw answers are kept for
  distractor analysis.

- reverse:

  optional reverse-keyed items: Item names, or a vector of 1 and -1 with
  one value per item (as in
  [`psych::reverse.code()`](https://rdrr.io/pkg/psych/man/reverse.code.html)).
  A reversed item is scored `min + max - x`.

- min, max:

  the lowest and highest possible item score, used for reverse-keying
  and for the difficulty of polytomous items. Default to the lowest and
  highest score observed across the items.

- criteria:

  optional criterion columns for
  [`ctt_validity()`](https://www.okanbulut.com/mirtverse/reference/ctt_validity.md).

- groups:

  optional group columns for
  [`ctt_dif()`](https://www.okanbulut.com/mirtverse/reference/ctt_dif.md)
  and group plots.

- id:

  optional id column, kept out of the analysis.

- missing:

  optional codes that mean "missing" (for example `9` or `c(98, 99)`);
  they become `NA` in the item columns.

## Value

An object of class `ctt_data`: A list with `items` (the scored item
responses), `raw` (the unscored answers, when `key` is given), `key`,
`reversed` (names of reversed items), `criteria`, `groups`, `type`
(`"binary"` or `"polytomous"`), `min` and `max`.

## Examples

``` r
x <- ctt_data(Science)
x
#> CTT data: 392 people, 4 polytomous items (scores 1 to 4)
#> Missing item responses: 0.0%
```
