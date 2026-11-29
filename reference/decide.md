# Record a decision at a crew checkpoint

`decide()` is how a person moves a crew past a checkpoint. Each decision
is recorded in the pipeline's log next to what the crew recommended.

## Usage

``` r
decide(
  p,
  action = c("approve", "edit", "stop"),
  note = "",
  drop = NULL,
  reviews = NULL,
  resume = TRUE,
  verbose = interactive()
)

checkpoint(p)
```

## Arguments

- p:

  a pipeline waiting at a crew checkpoint (see
  [`run_crew()`](https://www.okanbulut.com/mirtverse/reference/run_crew.md)).

- action:

  `"approve"`, `"edit"` or `"stop"`.

- note:

  the reason for the decision, kept in the log and the report.

- drop:

  for `"edit"`: Ids of items to reject (see
  [`reject_items()`](https://www.okanbulut.com/mirtverse/reference/revise_items.md)).

- reviews:

  for `"approve"` at the review checkpoint: The completed review packet
  (a path or a data frame), passed to
  [`read_reviews()`](https://www.okanbulut.com/mirtverse/reference/review_packet.md).

- resume:

  logical; let the crew carry on after the decision.

- verbose:

  logical; print the next checkpoint.

## Value

The pipeline.

`checkpoint()` returns an object of class `mv_checkpoint` (a list with
the stage, why the crew stopped, what it recommends, the open flags and
what the agents proposed), or `NULL` when the crew is not waiting.

## Details

- `"approve"`: Accept the stage's work. Open `info` and `review` flags
  of the stage are acknowledged with
  [`acknowledge()`](https://www.okanbulut.com/mirtverse/reference/acknowledge.md);
  open `block` flags are overridden with
  [`override()`](https://www.okanbulut.com/mirtverse/reference/acknowledge.md),
  which needs a `note` that says why it is safe to continue. At the
  review checkpoint, pass the completed review packet as `reviews` (read
  with
  [`read_reviews()`](https://www.okanbulut.com/mirtverse/reference/review_packet.md));
  the crew then stops again to show the reviewers' flags.

- `"edit"`: You changed the stage's work, for example with
  [`set_blueprint()`](https://www.okanbulut.com/mirtverse/reference/set_blueprint.md)
  or
  [`add_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md)
  before calling `decide()`, or by rejecting items with `drop`. The crew
  runs the stage again (writing items for cells that are now short,
  revising flagged items) and stops again if needed.

- `"stop"`: End the run. The pipeline keeps everything done so far, and
  you can continue by hand with the pipeline functions.
