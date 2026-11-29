# Run a crew through the pipeline, stopping at checkpoints

`run_crew()` lets a crew from
[`mv_crew()`](https://www.okanbulut.com/mirtverse/reference/mv_agent.md)
work through the pipeline's early stages: Blueprint (0), item generation
(1) and item review (2). After each stage it runs the stage's checks and
decides whether a person must look first (see `ask` in
[`mv_crew()`](https://www.okanbulut.com/mirtverse/reference/mv_agent.md)).
At a checkpoint it stops, prints what the agents did and which flags are
open, and returns the pipeline. Record a decision with
[`decide()`](https://www.okanbulut.com/mirtverse/reference/decide.md),
which moves the crew on.

## Usage

``` r
run_crew(
  p,
  crew = NULL,
  brief = NULL,
  through = c("review", "generation", "blueprint"),
  verbose = interactive()
)
```

## Arguments

- p:

  a pipeline from
  [`mv_pipeline()`](https://www.okanbulut.com/mirtverse/reference/mv_pipeline.md).

- crew:

  a crew from
  [`mv_crew()`](https://www.okanbulut.com/mirtverse/reference/mv_agent.md).
  When resuming, the pipeline's own crew is used.

- brief:

  for a pipeline without a blueprint: A plain-language description of
  the test, from which the designer drafts the blueprint. It should say
  what the test measures, for whom, and how scores will be used.

- through:

  the last stage to run: `"review"` (the default), `"generation"` or
  `"blueprint"`.

- verbose:

  logical; print each checkpoint.

## Value

The pipeline. While the crew waits for a person, `checkpoint(p)` shows
why.

## Details

In the item generation stage, the writer writes items, the reviewer
checks them, and the writer revises the items with `key_check`,
`invalid_key`, `distractor` or `rubric_incomplete` flags, up to
`max_rounds` times, before a person sees them. In the review stage, the
reviewer screens the items and the crew writes the review packet; people
fill it in, and `decide(p, "approve", reviews = "review-packet.csv")`
reads it back.

Everything the crew does goes through ordinary pipeline functions, so it
is in the pipeline's code (`p$code`), log and report, and
[`crew_log()`](https://www.okanbulut.com/mirtverse/reference/crew_log.md)
lists which agent did what, with how many requests and at what cost.

## See also

[`decide()`](https://www.okanbulut.com/mirtverse/reference/decide.md),
[`checkpoint()`](https://www.okanbulut.com/mirtverse/reference/decide.md),
[`crew_log()`](https://www.okanbulut.com/mirtverse/reference/crew_log.md)

## Examples

``` r
if (FALSE) { # \dontrun{
crew <- mv_crew(mv_agent("designer", provider = "claude"),
                mv_agent("writer", provider = "ollama"),
                mv_agent("reviewer", provider = "claude"), budget_usd = 5)
p <- run_crew(mv_pipeline("Grade 6 fractions"), crew,
              brief = "A 20-item multiple-choice quiz on adding and subtracting
                       fractions for grade 6, used to plan instruction.")
p <- decide(p, "approve", note = "Blueprint matches the curriculum")
p <- decide(p, "edit", drop = "G007", note = "Too close to G003")
p <- decide(p, "approve", reviews = "review-packet.csv")
crew_log(p)
} # }
```
