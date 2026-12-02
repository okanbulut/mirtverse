# Agent psychometrics: Measuring AI agents like test takers

AI agents are scored on benchmarks such as SWE-bench, where each task is
a real bug in an open-source project and the agent must write a patch
that passes the project’s tests. Leaderboards report one number per
agent: The share of tasks it resolved. Psychometrics has a lot to say
about that number.

An *agent* is two things at once: A **language model** (the part that
reasons and writes code) inside a **scaffold** (the program that gives
the model its tools, prompts and retries). The same model can score very
differently in two scaffolds, and leaderboards cannot say how much of a
score is the model and how much is the scaffold.

mirtverse treats tasks as test items and agents as test takers:

| Question | Function |
|----|----|
| How able is each agent, on a scale that does not depend on which tasks it ran? | [`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md) |
| How much of the difference comes from the model, and how much from the scaffold? | [`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md) |
| What makes a task hard? | `measure_agents(features = )` |
| How would a model do in a scaffold nobody has tried it in? | [`predict()`](https://rdrr.io/r/stats/predict.html) |
| How few tasks does a new agent need? | [`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md), [`agent_cat_check()`](https://www.okanbulut.com/mirtverse/reference/agent_cat_check.md) |

## The model

[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md)
fits one explanatory item response model (De Boeck and Wilson, 2004)
with the [eirm](https://CRAN.R-project.org/package=eirm) package. The
chance that agent *a* resolves task *j* is

``` math
\mathrm{logit}\,P = \theta_{\text{model}} + \gamma_{\text{scaffold}} + \delta_{\text{pair}} - b_j,
```

where model ability, scaffold gain and the part left for each pair are
crossed random effects, and task difficulty $`b_j`$ is partly explained
by task features. With no model or scaffold columns, it is the Rasch
model with agents as people.

## A simulated leaderboard

[`sim_agents()`](https://www.okanbulut.com/mirtverse/reference/sim_agents.md)
simulates a leaderboard with known answers: 12 models, 5 scaffolds, and
200 tasks from three repositories, with half of the model and scaffold
pairs run.

``` r

library(mirtverse)
#> Loading required package: mirt
#> Loading required package: stats4
#> Loading required package: lattice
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

``` r

fit <- measure_agents(sim$results, features = c("repo", "size"))
fit
#> <mv_agent_irt> 30 agents, 200 tasks, 6000 results
#> Model: y ~ 1 + repo + size + (1|model) + (1|scaffold) + (1|agent) + (1|task) 
#> Agent reliability: 0.95
#> Where ability differences come from:
#>   Language model              58%
#>   Scaffold                    39%
#>   Model and scaffold pair      3%
#> Task features explain 34% of task difficulty.
#>   repo: beta                 +1.00 logits (SE 0.23)
#>   repo: gamma                -0.76 logits (SE 0.23)
#>   size                       +0.56 logits (SE 0.10)
#> Top agents:
#>   model-04 / scaffold-E                    ability +1.17 (SE 0.17), resolved 71%
#>   model-04 / scaffold-A                    ability +1.08 (SE 0.18), resolved 74%
#>   model-04 / scaffold-D                    ability +1.05 (SE 0.17), resolved 67%
#>   model-08 / scaffold-E                    ability +0.87 (SE 0.17), resolved 68%
#>   model-05 / scaffold-C                    ability +0.85 (SE 0.17), resolved 68%
```

The printout answers the leaderboard’s hidden question: Most of the
spread in ability comes from the language model, a large part from the
scaffold, and very little from the particular pair. Patch size and the
repository explain a third of what makes tasks hard.

``` r

gg_agents(fit, "variance")
```

![](agent-psychometrics_files/figure-html/unnamed-chunk-4-1.png)

``` r

gg_agents(fit, "agents", top = 20)
```

![](agent-psychometrics_files/figure-html/unnamed-chunk-5-1.png)

Abilities and difficulties are on one logit scale, so an agent resolves
a task as hard as its ability half the time:

``` r

gg_agents(fit, "wright")
```

![](agent-psychometrics_files/figure-html/unnamed-chunk-6-1.png)

``` r

gg_agents(fit, "effects")
```

![](agent-psychometrics_files/figure-html/unnamed-chunk-7-1.png)

Because the data are simulated, we can check the estimates against the
truth:

``` r

truth <- sim$truth$pairs
cor(fit$agents$ability, truth$ability[match(fit$agents$agent, truth$agent)])
#> [1] 0.9868221
```

## Pairs nobody has run

Running every model in every scaffold costs money and time.
[`predict()`](https://rdrr.io/r/stats/predict.html) gives every pair’s
ability and expected resolve rate from its model’s and its scaffold’s
effects, including the pairs that were never run (`run = FALSE`):

``` r

pr <- predict(fit)
head(pr[!pr$run, ])
#> # A tibble: 6 × 6
#>   model    scaffold   run   ability    se resolve_rate
#>   <chr>    <chr>      <lgl>   <dbl> <dbl>        <dbl>
#> 1 model-04 scaffold-C FALSE    1.82 0.351        0.801
#> 2 model-11 scaffold-C FALSE    1.78 0.363        0.797
#> 3 model-08 scaffold-C FALSE    1.44 0.361        0.752
#> 4 model-09 scaffold-C FALSE    1.16 0.362        0.711
#> 5 model-11 scaffold-E FALSE    1.15 0.349        0.710
#> 6 model-11 scaffold-D FALSE    1.14 0.353        0.708
```

How close are those predictions? For the pairs nobody ran:

``` r

key <- match(paste(pr$model, pr$scaffold), paste(truth$model, truth$scaffold))
new <- !pr$run
c(correlation = cor(pr$ability[new], truth$ability[key][new]),
  rate_error  = mean(abs(pr$resolve_rate[new] - truth$resolve_rate[key][new])))
#> correlation  rate_error 
#>  0.97184687  0.03968795
```

A model or scaffold the fit has never seen counts as average, with a
wider standard error.

## Testing a new agent on a few tasks

A full benchmark run is expensive.
[`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md)
tests a new agent the way computerized adaptive testing tests a person:
Each next task is the one closest to the agent’s current estimated
ability, where a single result says the most. Give it a function that
runs the agent on one task and returns 1 or 0. Here a simulated agent
with an ability of 1 logit stands in:

``` r

b <- setNames(fit$tasks$difficulty, fit$tasks$task)
run_task <- function(task) rbinom(1, 1, plogis(1 - b[[task]]))
set.seed(2)
new_agent <- agent_cat(fit, run_task, max_tasks = 30)
new_agent
#> <mv_agent_cat> Adaptive testing: 30 of 200 tasks
#> Ability: +0.87 (SE 0.34)
#> Expected resolve rate on all tasks: 67% (95% interval 55% to 78%)
#> Would rank 4 of 31 measured agents.
```

With real agents, `run_task()` would start the agent on that task and
run the task’s tests. If the results are already known, pass them as a
named vector instead.

[`agent_cat_check()`](https://www.okanbulut.com/mirtverse/reference/agent_cat_check.md)
replays adaptive testing for every measured agent with its own results,
and compares short adaptive tests and random task sets of the same
length with the full benchmark:

``` r

check <- agent_cat_check(fit, sim$results, lengths = c(10, 25, 50, 100), seed = 1)
check
#> # A tibble: 8 × 6
#>   method   tasks correlation rank_correlation   rmse rate_error
#>   <chr>    <dbl>       <dbl>            <dbl>  <dbl>      <dbl>
#> 1 adaptive    10       0.729            0.758 0.490      0.0696
#> 2 adaptive    25       0.818            0.816 0.409      0.0514
#> 3 adaptive    50       0.962            0.974 0.200      0.0264
#> 4 adaptive   100       0.991            0.990 0.0967     0.0135
#> 5 random      10       0.609            0.613 0.571      0.0780
#> 6 random      25       0.837            0.812 0.396      0.0548
#> 7 random      50       0.938            0.928 0.248      0.0342
#> 8 random     100       0.982            0.987 0.147      0.0206
autoplot(check)
```

![](agent-psychometrics_files/figure-html/unnamed-chunk-12-1.png)

## Real SWE-bench runs

The SWE-bench team publishes every submitted run, task by task, in
<https://github.com/SWE-bench/experiments>. mirtverse does not ship
these results; read them from a local copy:

``` r

# in a terminal:
# git clone --depth 1 --filter=blob:none --sparse https://github.com/SWE-bench/experiments
# cd experiments && git sparse-checkout set evaluation/verified

runs <- read_swebench("experiments")
fit <- measure_agents(runs, features = "repo")
fit
gg_agents(fit, "variance")
agent_cat_check(fit, runs, lengths = c(10, 25, 50, 100))
```

On the 168 runs of SWE-bench Verified we read in November 2026 (84,000
results), the fit took about three minutes. Short adaptive tests did
well: Abilities from 25 adaptive tasks correlated .98 with abilities
from all 500 tasks, against .95 for 25 random tasks, and the expected
resolve rate was off by about 3 percentage points.

The real leaderboard has many models that appear in only one scaffold,
so the split between model and scaffold rests on the models that were
run in more than one. The tags in each run’s `metadata.yaml` decide what
counts as the same model and the same scaffold; clean them first if the
same model is spelled two ways.

## Limits

These are measurement models, not explanations of how agents work.
Ability here is ability on the tasks in the benchmark; a benchmark made
of one kind of task measures that kind of task. Adaptive testing assumes
the task difficulties are known, so it works best when many agents set
them, and
[`agent_cat_check()`](https://www.okanbulut.com/mirtverse/reference/agent_cat_check.md)
is a little optimistic because the agents it replays helped set the
difficulties.

## Further reading

- Bulut, O. (2026). Model or Scaffold? Decomposing the ability of AI
  coding agents with explanatory item response theory.
  *arXiv:2611.41619*. <https://arxiv.org/abs/2611.41619>. The study
  behind these functions, with SWE-bench Verified and Terminal-Bench
  2.0.
- De Boeck, P., & Wilson, M. (Eds.). (2004). *Explanatory item response
  models*. Springer.
- Bulut, O., Gorgun, G., & Yildirim-Erbasli, S. N. (2021). Estimating
  explanatory extensions of dichotomous and polytomous Rasch models: The
  eirm package in R. *Psych, 3*(3), 308-321.
- Polo, F. M., et al. (2024). tinyBenchmarks: Evaluating LLMs with fewer
  examples. *Proceedings of ICML*.
- Hofmann, V., et al. (2025). Fluid language model benchmarking.
  *arXiv:2509.11106*.
- Jimenez, C. E., et al. (2024). SWE-bench: Can language models resolve
  real-world GitHub issues? *Proceedings of ICLR*.
