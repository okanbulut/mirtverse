# Revise flagged items or take items out of the pool

`revise_items()` sends items the checks flagged back to a language model
(the item writer) together with what the checks found, and replaces each
item with the revised version under the same id. Multiple-choice items
are then answered again without the key
([`verify_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md)),
and the item generation checks run again, so a revision that does not
fix the problem stays flagged. A crew
([`run_crew()`](https://www.okanbulut.com/mirtverse/reference/run_crew.md))
does this for up to `max_rounds` rounds before a person sees the items.

## Usage

``` r
revise_items(
  p,
  ids = NULL,
  provider = NULL,
  model = NULL,
  verifier = NULL,
  instructions = NULL
)

reject_items(p, items, note = "")
```

## Arguments

- p:

  a pipeline with items from
  [`generate_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md)
  or
  [`add_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md).

- ids:

  items to revise. Defaults to every item with an open `key_check`,
  `invalid_key`, `distractor` or `rubric_incomplete` flag.

- provider, model:

  the language model that revises; see
  [`mv_ask_setup()`](https://www.okanbulut.com/mirtverse/reference/mv_ask_setup.md).
  An agent from
  [`mv_agent()`](https://www.okanbulut.com/mirtverse/reference/mv_agent.md)
  also works.

- verifier:

  the language model that checks revised multiple-choice items; defaults
  to `provider`.

- instructions:

  optional extra instructions for the writer.

- items:

  for `reject_items()`, ids of the items to reject.

- note:

  for `reject_items()`, the reason, kept in the log.

## Value

The pipeline with the items replaced (or rejected) and the item
generation checks run again.

## Details

`reject_items()` sets items' status to `"rejected"`, so they leave the
pool: Later stages, coverage counts and the review packet skip them. The
items stay in `p$items` with their history.

Every revision is recorded in the item's `source` (for example
`"AI: Claude; revised by AI: Claude"`), in the log and in the pipeline's
code.

## See also

[`generate_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md),
[`run_crew()`](https://www.okanbulut.com/mirtverse/reference/run_crew.md)

## Examples

``` r
if (FALSE) { # \dontrun{
p <- generate_items(p)
flags(p, stage = "generation")
p <- revise_items(p)               # every item with a fixable flag
p <- reject_items(p, "G004", note = "Off topic")
} # }
```
