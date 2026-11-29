# Predict agents that were never run

Predicts the ability and resolve rate of model and scaffold pairs from a
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md)
fit, including pairs that were never run together: A new pair's ability
is its model's effect plus its scaffold's effect. A model or scaffold
the fit has not seen counts as average, with a wider standard error.

## Usage

``` r
# S3 method for class 'mv_agent_irt'
predict(object, newdata = NULL, tasks = NULL, ...)
```

## Arguments

- object:

  an `mv_agent_irt` object from
  [`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md).

- newdata:

  a data frame with `model` and `scaffold` columns. By default, every
  model and scaffold pair in the fit.

- tasks:

  the tasks the resolve rate is averaged over, as task names. Defaults
  to all tasks in the fit.

- ...:

  not used.

## Value

`newdata` with `run` (whether the pair is in the data), `ability`, `se`
and `resolve_rate`: The expected share of `tasks` the pair resolves.

## See also

Other agent psychometrics:
[`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md),
[`agent_cat_check()`](https://www.okanbulut.com/mirtverse/reference/agent_cat_check.md),
[`gg_agents()`](https://www.okanbulut.com/mirtverse/reference/gg_agents.md),
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md),
[`read_swebench()`](https://www.okanbulut.com/mirtverse/reference/read_swebench.md),
[`sim_agents()`](https://www.okanbulut.com/mirtverse/reference/sim_agents.md)
