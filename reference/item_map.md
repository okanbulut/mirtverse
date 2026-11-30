# Item map for Bookmark standard setting

Locates every item (and every score category of a polytomous item) on
the ability scale at the response probability `rp`: The ability at which
a test taker has probability `rp` of answering correctly (or of reaching
that category or higher). Sorted by location, this is the ordered item
booklet of the Bookmark method; a panelist's bookmark translates to a
cut at the location of the bookmarked item.

## Usage

``` r
item_map(
  p,
  rp = 0.67,
  form = NULL,
  rp_rule = c("fixed", "guessing"),
  guess = NULL
)
```

## Arguments

- p:

  a calibrated pipeline.

- rp:

  response probability (RP), commonly 0.67 (two thirds) or 0.50. Lower
  values suit formats where success is harder to show, such as
  constructed responses scored on several categories.

- form:

  optional fixed form number from
  [`assemble_forms()`](https://www.okanbulut.com/mirtverse/reference/assemble_forms.md).

- rp_rule:

  `"fixed"` (every item uses `rp`) or `"guessing"`, an adjusted response
  probability for items a test taker can guess: The target is
  `g + (1 - g) * rp`, where `g` is the item's lower asymptote from a 3PL
  model, or `guess` when the model has none. A 3PL item with `g = 0.25`
  and `rp = 0.67` is then placed where the probability is 0.75, so that
  `rp` is the success rate above chance. Polytomous items keep `rp`.

- guess:

  chance level for `rp_rule = "guessing"` when the model has no lower
  asymptote, such as `1/4` for four-option items fitted with a 2PL.

## Value

A tibble with one row per item category: `page` (position in the
booklet), `item`, `category`, `rp` (the item's target probability) and
`theta`, the location at that probability. Items that never reach `rp`
(a lower asymptote above it) have `NA` and come last.

## Examples

``` r
# \donttest{
p <- calibrate(add_responses(mv_pipeline(), Science), model = "graded")
#> Warning: Calibration is running with 1 review open flag(s) from earlier stages:
#>   #1 [review] sparse_category: Comfort (category 1: n = 5)
#> Flags only warn because strict = FALSE. See flags(p).
item_map(p)
#> # A tibble: 12 × 5
#>     page item    category    rp theta
#>    <int> <chr>      <int> <dbl> <dbl>
#>  1     1 Comfort        1  0.67 -3.99
#>  2     2 Benefit        1  0.67 -2.41
#>  3     3 Future         1  0.67 -1.97
#>  4     4 Work           1  0.67 -1.81
#>  5     5 Comfort        2  0.67 NA   
#>  6     6 Comfort        3  0.67 NA   
#>  7     7 Work           2  0.67 NA   
#>  8     8 Work           3  0.67 NA   
#>  9     9 Future         2  0.67 NA   
#> 10    10 Future         3  0.67 NA   
#> 11    11 Benefit        2  0.67 NA   
#> 12    12 Benefit        3  0.67 NA   
# }
```
