# Check how few tasks adaptive testing needs

Replays adaptive testing
([`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md))
for every agent in a
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md)
fit, using the agent's own results, and compares the ability from a
short test with the ability from all tasks. Random task sets of the same
length are the baseline. This shows how many tasks a new agent needs
before its estimate is close to what the full benchmark would give.

## Usage

``` r
agent_cat_check(
  object,
  results,
  lengths = c(10, 25, 50, 100),
  agent = "agent",
  task = "task",
  score = "resolved",
  seed = NULL
)
```

## Arguments

- object:

  an `mv_agent_irt` object from
  [`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md).

- results:

  the data used to fit `object`.

- lengths:

  test lengths to try.

- agent, task, score:

  column names in `results`.

- seed:

  a random seed for the random task sets.

## Value

An `mv_agent_cat_check` object: A tibble with, for each test length and
method, the correlation and root mean squared difference between
short-test and full-test abilities and the mean absolute error of the
predicted resolve rate. Use
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) on
it.

## Details

The check reuses the agents that set the task difficulties, so it is a
little optimistic; with enough agents, the difference is small.

## See also

Other agent psychometrics:
[`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md),
[`gg_agents()`](https://www.okanbulut.com/mirtverse/reference/gg_agents.md),
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md),
[`predict.mv_agent_irt()`](https://www.okanbulut.com/mirtverse/reference/predict.mv_agent_irt.md),
[`read_swebench()`](https://www.okanbulut.com/mirtverse/reference/read_swebench.md),
[`sim_agents()`](https://www.okanbulut.com/mirtverse/reference/sim_agents.md)

## Examples

``` r
# \donttest{
if (requireNamespace("eirm", quietly = TRUE)) {
  sim <- sim_agents(n_models = 8, n_scaffolds = 3, n_tasks = 80, seed = 1)
  fit <- measure_agents(sim$results)
  agent_cat_check(fit, sim$results, lengths = c(5, 10, 20))
}
#> # A tibble: 6 × 6
#>   method   tasks correlation rank_correlation  rmse rate_error
#>   <chr>    <dbl>       <dbl>            <dbl> <dbl>      <dbl>
#> 1 adaptive     5       0.765            0.694 0.493     0.0724
#> 2 adaptive    10       0.889            0.825 0.344     0.0489
#> 3 adaptive    20       0.974            0.937 0.189     0.0286
#> 4 random       5       0.533            0.559 0.650     0.0912
#> 5 random      10       0.712            0.643 0.558     0.0830
#> 6 random      20       0.764            0.727 0.504     0.0724
# }
```
