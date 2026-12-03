# Define an assignment question

Describes one question of an assignment that
[`assignment_key()`](https://www.okanbulut.com/mirtverse/reference/assignment_key.md)
can answer for each group's data and
[`assignment_mark()`](https://www.okanbulut.com/mirtverse/reference/assignment_mark.md)
can mark.

## Usage

``` r
assignment_question(
  id,
  answer = NULL,
  type = c("number", "choice", "set", "text"),
  points = 1,
  tol = 0.01,
  prompt = NULL
)
```

## Arguments

- id:

  a short question id, such as `"Q4"` or `"A1_alpha"`.

- answer:

  a function that takes one group's data and returns the correct answer.
  Not used for `"text"` questions.

- type:

  `"number"`, `"choice"`, `"set"` or `"text"`.

- points:

  the points the question is worth.

- tol:

  for `"number"` questions, the largest difference from the key that
  still counts as correct.

- prompt:

  optional question text, shown on the answer sheet.

## Value

An object of class `assignment_question`.

## Details

Four types are available:

- `"number"`: A single number, marked correct when it is within `tol` of
  the key.

- `"choice"`: One answer, such as an item name or a model. The key can
  hold several acceptable answers. Marked correct when the answer
  matches one of them, ignoring case and spaces at either end.

- `"set"`: Several answers, such as all flagged items. Students separate
  them with commas or semicolons. Each right answer earns its share of
  the points and each wrong one takes a share away, with a floor of
  zero.

- `"text"`: A written answer that you mark by hand. It has no key, and
  its mark comes from the `written` argument of
  [`assignment_mark()`](https://www.okanbulut.com/mirtverse/reference/assignment_mark.md).

## See also

[`assignment_data()`](https://www.okanbulut.com/mirtverse/reference/assignment_data.md),
[`assignment_key()`](https://www.okanbulut.com/mirtverse/reference/assignment_key.md),
[`assignment_sheet()`](https://www.okanbulut.com/mirtverse/reference/assignment_sheet.md),
[`assignment_mark()`](https://www.okanbulut.com/mirtverse/reference/assignment_mark.md).

## Examples

``` r
q <- assignment_question("alpha", function(d) ctt_reliability(d)$alpha,
                         points = 1, tol = 0.01, prompt = "Coefficient alpha (2 decimals)")
q
#> <assignment question alpha: number, 1 point, tolerance 0.01>
#> Coefficient alpha (2 decimals) 
```
