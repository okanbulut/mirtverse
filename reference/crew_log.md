# What each agent of a crew did

What each agent of a crew did

## Usage

``` r
crew_log(p)
```

## Arguments

- p:

  a pipeline that a crew has worked on (see
  [`run_crew()`](https://www.okanbulut.com/mirtverse/reference/run_crew.md)).

## Value

A tibble with one row per event: `time`, `stage`, `who` (an agent,
`"crew"` or `"person"`), `action`, `detail`, `requests` (model requests
the agent made in that step) and `cost_usd` (as reported by ellmer; `NA`
when unknown).

## See also

[`run_crew()`](https://www.okanbulut.com/mirtverse/reference/run_crew.md),
[`decide()`](https://www.okanbulut.com/mirtverse/reference/decide.md)
