# Test a new agent adaptively

Estimates a new agent's ability from a small set of tasks chosen one at
a time, as in computerized adaptive testing: Each next task is the one
whose difficulty is closest to the agent's current estimated ability,
where it gives the most information. Task difficulties come from a
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md)
fit, so the new agent lands on the same scale as the agents already
measured.

## Usage

``` r
agent_cat(
  object,
  answer,
  max_tasks = 30,
  se_stop = 0.3,
  min_tasks = 5,
  select = c("adaptive", "random"),
  verbose = FALSE
)
```

## Arguments

- object:

  an `mv_agent_irt` object from
  [`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md).

- answer:

  how to run a task: A function that takes a task name and returns 1 if
  the agent resolved it and 0 if not (for example, one that runs the
  agent on that task), or a named vector of results already known, one
  per task.

- max_tasks:

  the most tasks to run.

- se_stop:

  stop once the standard error of ability is at most this.

- min_tasks:

  run at least this many tasks.

- select:

  `"adaptive"` (the default) or `"random"` (for comparison).

- verbose:

  print each step.

## Value

An `mv_agent_cat` object: `ability`, `se`, `resolve_rate` (the expected
share of all the fit's tasks the agent resolves, with
`resolve_rate_ci`), `rank` (where it would place among the measured
agents) and `history` (each task run, the result and the estimate after
it).

## References

Polo, F. M., et al. (2024). tinyBenchmarks: Evaluating LLMs with fewer
examples. *Proceedings of ICML*.

Hofmann, V., et al. (2025). Fluid language model benchmarking.
*arXiv:2509.11106*.

## See also

Other agent psychometrics:
[`agent_cat_check()`](https://www.okanbulut.com/mirtverse/reference/agent_cat_check.md),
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
  # a new agent of ability 1 logit, answering tasks as they come
  b <- setNames(fit$tasks$difficulty, fit$tasks$task)
  run_task <- function(task) rbinom(1, 1, plogis(1 - b[[task]]))
  agent_cat(fit, run_task, max_tasks = 20)
}
#> <mv_agent_cat> Adaptive testing: 20 of 80 tasks
#> Ability: +0.72 (SE 0.41)
#> Expected resolve rate on all tasks: 72% (95% interval 57% to 83%)
#> Would rank 3 of 13 measured agents.
# }
```
