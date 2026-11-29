# Read SWE-bench style agent runs

Reads the per-task results of AI agent runs from a local copy of the
SWE-bench experiments repository
(<https://github.com/SWE-bench/experiments>) into one row per run and
task, ready for
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md).
Each run is an *agent*: A language model inside a scaffold (the program
that gives the model its tools, prompts and retries).

## Usage

``` r
read_swebench(path, split = c("verified", "lite", "test", "multimodal"))
```

## Arguments

- path:

  the folder of the cloned repository, or its `evaluation/<split>`
  folder.

- split:

  the benchmark split: `"verified"` (500 tasks), `"lite"`, `"test"` or
  `"multimodal"`.

## Value

A tibble with one row per run and task: `agent` (the run's folder name),
`name`, `model`, `scaffold`, `task`, `repo` (the repository the task
comes from) and `resolved` (1 if the agent's patch passed the task's
tests, else 0). A task a run did not submit counts as unresolved, as on
the SWE-bench leaderboard.

## Details

Clone the repository first; only the `evaluation` folder is needed:
`git clone --depth 1 --filter=blob:none --sparse https://github.com/SWE-bench/experiments`,
then `git sparse-checkout set evaluation/verified`.

## See also

Other agent psychometrics:
[`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md),
[`agent_cat_check()`](https://www.okanbulut.com/mirtverse/reference/agent_cat_check.md),
[`gg_agents()`](https://www.okanbulut.com/mirtverse/reference/gg_agents.md),
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md),
[`predict.mv_agent_irt()`](https://www.okanbulut.com/mirtverse/reference/predict.mv_agent_irt.md),
[`sim_agents()`](https://www.okanbulut.com/mirtverse/reference/sim_agents.md)

## Examples

``` r
if (FALSE) { # \dontrun{
runs <- read_swebench("~/experiments")
fit <- measure_agents(runs, features = "repo")
} # }
```
