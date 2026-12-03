# Answer key for each group

Runs every question's `answer` function on every group's dataset, so
each group is marked against the answers its own data give.

## Usage

``` r
assignment_key(datasets, questions, file = NULL)
```

## Arguments

- datasets:

  a named list of data frames, usually from
  [`assignment_data()`](https://www.okanbulut.com/mirtverse/reference/assignment_data.md).

- questions:

  a list of
  [`assignment_question()`](https://www.okanbulut.com/mirtverse/reference/assignment_question.md)
  objects.

- file:

  optional CSV file to save the key to. Keep it private.

## Value

An `assignment_key` tibble with one row per group and question: `group`,
`id`, `type`, `points`, `tol` and `key` (the answers as text; a set or
several acceptable answers are separated by `"; "`). The questions are
kept in the `questions` attribute.

## Examples

``` r
qs <- list(
  assignment_question("alpha", function(d) ctt_reliability(d)$alpha, tol = 0.01),
  assignment_question("hardest", function(d) {
    it <- ctt_items(d)$table
    it$item[which.min(it$difficulty)]
  }, type = "choice"))
sets <- assignment_data(nfc[, sprintf("nfc%02d", 1:16)], groups = 2, seed = 1)
assignment_key(sets, qs)
#> <assignment key: 2 groups, 2 questions, 2 points>
#> # A tibble: 4 × 6
#>   group   id      type   points   tol key      
#>   <chr>   <chr>   <chr>   <dbl> <dbl> <chr>    
#> 1 group01 alpha   number      1  0.01 0.3803209
#> 2 group01 hardest choice      1 NA    nfc15    
#> 3 group02 alpha   number      1  0.01 0.3322262
#> 4 group02 hardest choice      1 NA    nfc15    
```
