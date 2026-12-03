# Make a dataset for each group

Draws a different random subsample of `data` for each group, so that
every group runs the same analysis on its own data and gets its own
answers. The draws are reproducible: The same `seed` always gives every
group the same rows.

## Usage

``` r
assignment_data(data, groups, size = 0.8, seed = 507, dir = NULL)
```

## Arguments

- data:

  a data frame with one row per person.

- groups:

  the number of groups, or a character vector of group names. Numbers
  become names such as `"group01"`.

- size:

  the share of rows each group gets (between 0 and 1), or a whole number
  of rows.

- seed:

  a random seed. Keep it private: With the seed and the full data,
  anyone can rebuild the keys.

- dir:

  optional folder. When given, each dataset is written there as
  `<group>.csv`.

## Value

A named list with one data frame per group, invisibly when `dir` is
given.

## Examples

``` r
sets <- assignment_data(nfc, groups = 3, size = 0.8, seed = 507)
sapply(sets, nrow)
#> group01 group02 group03 
#>     967     967     967 
```
