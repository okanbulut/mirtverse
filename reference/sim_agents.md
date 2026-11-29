# Simulate agent runs with known abilities

Simulates which tasks each agent resolves when agents are language
models crossed with scaffolds, so that
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md),
[`predict.mv_agent_irt()`](https://www.okanbulut.com/mirtverse/reference/predict.mv_agent_irt.md)
and
[`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md)
can be checked against the truth. Not every model is run in every
scaffold, as on real leaderboards.

## Usage

``` r
sim_agents(
  n_models = 12,
  n_scaffolds = 5,
  n_tasks = 200,
  sd_model = 1,
  sd_scaffold = 0.6,
  sd_agent = 0.2,
  sd_task = 1.2,
  size_effect = 0.6,
  repo_effects = c(alpha = 0, beta = 0.8, gamma = -0.5),
  observed = 0.5,
  seed = NULL
)
```

## Arguments

- n_models, n_scaffolds, n_tasks:

  numbers of models, scaffolds and tasks.

- sd_model, sd_scaffold, sd_agent, sd_task:

  standard deviations (logits) of model ability, scaffold gain, the
  agent-specific part of ability and the task difficulty left after the
  task features.

- size_effect, repo_effects:

  how much harder a task is per standard deviation of its patch size
  (`size`) and in each repository (`repo`), in logits.

- observed:

  the share of model and scaffold pairs that were run.

- seed:

  a random seed.

## Value

A list with `results` (one row per agent and task, as from
[`read_swebench()`](https://www.okanbulut.com/mirtverse/reference/read_swebench.md)),
`tasks` (the task features) and `truth` (the true model, scaffold, agent
and task parameters, with `pairs`: Every model and scaffold pair, run or
not, with its true ability and resolve rate).

## See also

Other agent psychometrics:
[`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md),
[`agent_cat_check()`](https://www.okanbulut.com/mirtverse/reference/agent_cat_check.md),
[`gg_agents()`](https://www.okanbulut.com/mirtverse/reference/gg_agents.md),
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md),
[`predict.mv_agent_irt()`](https://www.okanbulut.com/mirtverse/reference/predict.mv_agent_irt.md),
[`read_swebench()`](https://www.okanbulut.com/mirtverse/reference/read_swebench.md)

## Examples

``` r
sim <- sim_agents(seed = 1)
head(sim$results)
#> # A tibble: 6 × 7
#>   agent                 model    scaffold   task     repo   size resolved
#>   <chr>                 <chr>    <chr>      <chr>    <chr> <dbl>    <int>
#> 1 model-01 / scaffold-A model-01 scaffold-A task-001 alpha -0.63        1
#> 2 model-01 / scaffold-A model-01 scaffold-A task-002 alpha -0.34        1
#> 3 model-01 / scaffold-A model-01 scaffold-A task-003 beta  -1.16        1
#> 4 model-01 / scaffold-A model-01 scaffold-A task-004 beta   1.8         0
#> 5 model-01 / scaffold-A model-01 scaffold-A task-005 alpha -0.33        1
#> 6 model-01 / scaffold-A model-01 scaffold-A task-006 beta  -1.61        1
```
