# Blank answer sheet for students

Writes the answer sheet that each group fills in: One row per question,
with an empty `answer` column. The sheet carries no answers, so it is
safe to post.

## Usage

``` r
assignment_sheet(questions, file = NULL, group = "")
```

## Arguments

- questions:

  a list of
  [`assignment_question()`](https://www.okanbulut.com/mirtverse/reference/assignment_question.md)
  objects.

- file:

  optional CSV file to write.

- group:

  optional group name to fill in on the sheet.

## Value

A tibble with `group`, `id`, `type`, `points`, `prompt` and `answer`,
invisibly when `file` is given.

## Examples

``` r
qs <- list(assignment_question("alpha", function(d) 0, prompt = "Coefficient alpha"),
           assignment_question("map", type = "text", points = 3,
                               prompt = "Interpret the item-person map"))
assignment_sheet(qs, group = "group01")
#> # A tibble: 2 × 6
#>   group   id    type   points prompt                        answer              
#>   <chr>   <chr> <chr>   <dbl> <chr>                         <chr>               
#> 1 group01 alpha number      1 Coefficient alpha             ""                  
#> 2 group01 map   text        3 Interpret the item-person map "(write this one in…
```
