# Mark answer sheets against each group's key

Reads the groups' answer sheets, marks every number, choice and set
question against that group's key, adds the marks you gave the written
answers, and returns a gradebook.

## Usage

``` r
assignment_mark(
  answers,
  key,
  written = NULL,
  roster = NULL,
  column = "Assignment",
  file = NULL
)
```

## Arguments

- answers:

  a folder of answer-sheet CSV files (from
  [`assignment_sheet()`](https://www.okanbulut.com/mirtverse/reference/assignment_sheet.md)),
  a vector of such files, or a data frame with `group`, `id` and
  `answer` columns. When a sheet's `group` column is empty, the file
  name (without `.csv`) is used.

- key:

  an
  [`assignment_key()`](https://www.okanbulut.com/mirtverse/reference/assignment_key.md)
  result.

- written:

  optional marks for the `"text"` questions: A data frame with `group`,
  `id` and `points` columns.

- roster:

  optional data frame with a `group` column and one row per student,
  such as a gradebook export from your learning management system. Each
  student then gets their group's total.

- column:

  the name of the score column in the gradebook.

- file:

  optional CSV file to write the gradebook to.

## Value

An `assignment_marks` object: A list with `marks` (one row per group and
question: the answer, the key, `correct` and `points`), `totals` (one
row per group: `auto`, `written`, `total` and `max`) and `gradebook`
(`totals`, or the roster with the `column` score added).

## Examples

``` r
qs <- list(assignment_question("alpha", function(d) ctt_reliability(d)$alpha, tol = 0.01),
           assignment_question("why", type = "text", points = 2))
sets <- assignment_data(nfc[, sprintf("nfc%02d", 1:16)], groups = 2, seed = 1)
key <- assignment_key(sets, qs)
answers <- data.frame(group = c("group01", "group02"), id = "alpha",
                      answer = c(key$key[key$group == "group01" & key$id == "alpha"], "0.5"))
written <- data.frame(group = c("group01", "group02"), id = "why", points = c(2, 1))
assignment_mark(answers, key, written = written)
#> <assignment marks: 2 groups, out of 3>
#> # A tibble: 2 × 5
#>   group    auto written total   max
#>   <chr>   <dbl>   <dbl> <dbl> <dbl>
#> 1 group01     1       2     3     3
#> 2 group02     0       1     1     3
```
