# Plot agent measurement results

Plot agent measurement results

## Usage

``` r
gg_agents(
  x,
  type = c("agents", "wright", "variance", "effects"),
  top = 30,
  ...
)

# S3 method for class 'mv_agent_irt'
autoplot(object, ...)

# S3 method for class 'mv_agent_cat_check'
autoplot(object, ...)
```

## Arguments

- x:

  an `mv_agent_irt` object from
  [`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md).

- type:

  `"agents"`: Each agent's ability with a 95% interval; `"wright"`:
  Agents and tasks on one scale; `"variance"`: Where ability differences
  come from; `"effects"`: How task features change difficulty.

- top:

  show at most this many agents.

- ...:

  not used.

- object:

  an `mv_agent_irt` or `mv_agent_cat_check` object.

## Value

A ggplot object.

## See also

Other agent psychometrics:
[`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md),
[`agent_cat_check()`](https://www.okanbulut.com/mirtverse/reference/agent_cat_check.md),
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md),
[`predict.mv_agent_irt()`](https://www.okanbulut.com/mirtverse/reference/predict.mv_agent_irt.md),
[`read_swebench()`](https://www.okanbulut.com/mirtverse/reference/read_swebench.md),
[`sim_agents()`](https://www.okanbulut.com/mirtverse/reference/sim_agents.md)
