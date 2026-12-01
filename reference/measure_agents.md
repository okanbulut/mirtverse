# Measure AI agents with item response theory

Treats benchmark tasks as test items and AI agents as test takers. One
explanatory item response model, fitted with the eirm package, splits
each agent's ability into the part that comes from its language model,
the part that comes from its scaffold and what is left for that pair,
and explains task difficulty with task features:

## Usage

``` r
measure_agents(
  results,
  features = NULL,
  tasks = NULL,
  agent = "agent",
  task = "task",
  score = "resolved",
  model = "model",
  scaffold = "scaffold"
)
```

## Arguments

- results:

  a data frame with one row per agent and task, such as from
  [`read_swebench()`](https://www.okanbulut.com/mirtverse/reference/read_swebench.md)
  or
  [`sim_agents()`](https://www.okanbulut.com/mirtverse/reference/sim_agents.md).

- features:

  names of task feature columns in `results` (or `tasks`) that may
  explain difficulty, such as `"repo"` or patch size. Numeric features
  are entered as they are; others as factors.

- tasks:

  an optional data frame of task features with a column named as `task`.

- agent, task, score, model, scaffold:

  column names. `score` is 1 when the agent resolved the task and 0 when
  it did not. Set `model` or `scaffold` to `NULL` when the data have no
  such column.

## Value

An `mv_agent_irt` object: A list with `agents` (resolve rate, ability,
and `se`: The standard error of the ability given the agent's own
results), `tasks` (difficulty), `models` and `scaffolds` (their
effects), `variance` (how much of the spread in ability comes from
models, scaffolds and pairs, and the task spread), `effects` (feature
effects on difficulty, in logits; positive = harder), `reliability` and
`fit` (the [`lme4::glmer()`](https://rdrr.io/pkg/lme4/man/glmer.html)
model). Use [`tidy()`](https://generics.r-lib.org/reference/tidy.html),
[`glance()`](https://generics.r-lib.org/reference/glance.html),
[`predict()`](https://rdrr.io/r/stats/predict.html) and
[`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) on
it.

## Details

\$\$\mathrm{logit}\\P(\text{agent } a \text{ resolves task } j) =
\theta\_{m(a)} + \gamma\_{s(a)} + \delta_a - b_j,\$\$

with \\b_j = -(\mu + x_j'\beta + u_j)\\: Model ability \\\theta\\,
scaffold gain \\\gamma\\, agent residual \\\delta\\ and task residual
\\u\\ are crossed random effects; task features \\x_j\\ are fixed
effects. With no `model` or `scaffold` column, this is the Rasch model
with agents as people.

Abilities and difficulties are on one logit scale, so an agent whose
ability equals a task's difficulty resolves it half the time. A
difference of 1 logit between two agents is the same on every task,
unlike a difference in resolve rates, which shrinks for very easy and
very hard tasks.

## References

De Boeck, P., & Wilson, M. (Eds.). (2004). *Explanatory item response
models*. Springer.

Bulut, O., Gorgun, G., & Yildirim-Erbasli, S. N. (2021). Estimating
explanatory extensions of dichotomous and polytomous Rasch models: The
eirm package in R. *Psych, 3*(3), 308-321.

Bulut, O. (2026). Model or Scaffold? Decomposing the ability of AI
coding agents with explanatory item response theory. *arXiv:2611.41619*.
<https://arxiv.org/abs/2611.41619>

## See also

Other agent psychometrics:
[`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md),
[`agent_cat_check()`](https://www.okanbulut.com/mirtverse/reference/agent_cat_check.md),
[`gg_agents()`](https://www.okanbulut.com/mirtverse/reference/gg_agents.md),
[`predict.mv_agent_irt()`](https://www.okanbulut.com/mirtverse/reference/predict.mv_agent_irt.md),
[`read_swebench()`](https://www.okanbulut.com/mirtverse/reference/read_swebench.md),
[`sim_agents()`](https://www.okanbulut.com/mirtverse/reference/sim_agents.md)

## Examples

``` r
# \donttest{
if (requireNamespace("eirm", quietly = TRUE)) {
  sim <- sim_agents(n_models = 8, n_scaffolds = 3, n_tasks = 80, seed = 1)
  fit <- measure_agents(sim$results, features = c("repo", "size"))
  fit
  autoplot(fit)
}

# }
```
