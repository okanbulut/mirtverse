# Launch the mirtverse workbench

Opens a point-and-click application for a complete IRT analysis: Load
and score data, explore items, let mirtverse pick a model or choose one
yourself, read the plain-language interpretation, inspect item health
cards and graphics, score examinees (with the empirical reliability of
the chosen scores), analyse response times, and download an HTML report.
The Pipeline tab runs the data through the assessment pipeline's intake
and calibration checks (or loads a pipeline saved from R), shows the
stage tracker, lets you record decisions about flags and simulates an
adaptive test from the calibrated items
([`simulate_cat()`](https://www.okanbulut.com/mirtverse/reference/simulate_cat.md),
which needs mirtCAT). The Knowledge graph tab draws and checks a graph
of concepts, prerequisites and items (an example or an uploaded
Q-matrix) and fits the confirmatory model it implies to the data. The
Agents tab starts an agent crew
([`run_crew()`](https://www.okanbulut.com/mirtverse/reference/run_crew.md))
that drafts a blueprint, writes and checks items and prepares human
review, and shows each checkpoint so you can approve, reject items or
stop the crew. The Standard setting tab runs Angoff, modified Angoff,
Yes/No or Bookmark rounds on the pipeline
([`set_standards()`](https://www.okanbulut.com/mirtverse/reference/set_standards.md)):
Download a blank rating sheet, upload the panel's ratings, and see the
panel's cuts, item feedback and impact. Every step is written into an R
script you can download, so the analysis is reproducible and a good way
to learn the R code.

## Usage

``` r
launch_workbench(data = NULL, pipeline = NULL, ...)

workbench_app(data = NULL, pipeline = NULL)
```

## Arguments

- data:

  optional data frame of item responses to start with.

- pipeline:

  optional pipeline from
  [`mv_pipeline()`](https://www.okanbulut.com/mirtverse/reference/mv_pipeline.md)
  to open in the Pipeline and Agents tabs, for example one waiting at a
  crew checkpoint.

- ...:

  passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html) (e.g.
  `launch.browser`, `port`).

## Value

Runs the app; returns nothing useful.

## Examples

``` r
if (interactive()) {
  launch_workbench()
  launch_workbench(expand.table(LSAT7))
}
```
