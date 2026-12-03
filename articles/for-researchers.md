# Start here: Researchers

mirtverse sits on top of mirt and leaves estimation alone. What it adds
is the work around a model: Tidy data frames for your pipeline, ggplot2
figures you can restyle, and reports you can attach to a paper.

## Your path in three steps

**1. Keep using mirt, get tidy outputs.** Any
[`mirt()`](https://philchalmers.github.io/mirt/reference/mirt.html)
model works:

``` r

library(mirtverse)
mod <- mirt(data, 1, itemtype = "2PL", verbose = FALSE)
tidy(mod)       # one row per parameter, with standard errors
glance(mod)     # one row of fit statistics
augment(mod)    # person scores added to the data
```

**2. Make figures for the paper.** Each `gg_*()` function returns a
ggplot2 object, and
[`theme_mirtverse()`](https://www.okanbulut.com/mirtverse/reference/theme_mirtverse.md)
gives a clean journal style:

``` r

gg_trace(mod, which.items = 1:4)
gg_wright(mod)
gg_q3(mod)          # local dependence
```

See the
[Gallery](https://www.okanbulut.com/mirtverse/articles/gallery.md) for
every figure type with its code.

**3. Go beyond the standard model.** Response-time models, DIF in one
call, and explanatory item models from item text:

``` r

fit_rt(mod, rt)                      # joint responses and response times
dif(data, group = group)             # DIF with effect sizes
d <- merge(itemtext, item_features(itemtext))
predict_difficulty(d, c("words", "max_digits", "decimals"))  # difficulty from item text
```

## Citing

Please cite both mirt and mirtverse. The paper that describes mirtverse
is a PsyArXiv preprint
([10.31234/osf.io/j9ya7_v1](https://doi.org/10.31234/osf.io/j9ya7_v1)).
`citation("mirtverse")` returns it with the package itself, mirt, and
the agent psychometrics study
([arXiv:2611.41619](https://arxiv.org/abs/2611.41619)) for work that
uses
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md).
The [authors
page](https://www.okanbulut.com/mirtverse/authors.html#citation) has
them too, and the book can be cited separately
([10.5281/zenodo.23885605](https://doi.org/10.5281/zenodo.23885605)).

## Related

- [Response
  times](https://www.okanbulut.com/mirtverse/articles/response-times.md)
  and the [AI
  Hub](https://www.okanbulut.com/mirtverse/articles/ai-hub.md) for newer
  methods.
- [Knowledge graphs and
  IRT](https://www.okanbulut.com/mirtverse/book/knowledge-graphs.md)
  (`mv_kg_*()`) and [knowledge
  tracing](https://www.okanbulut.com/mirtverse/book/knowledge-tracing.md)
  (`mv_kt_*()`) in the book.
- [Checking synthetic
  respondents](https://www.okanbulut.com/mirtverse/articles/synthetic-coverage.md)
  with
  [`synthetic_coverage()`](https://www.okanbulut.com/mirtverse/reference/synthetic_coverage.md),
  for studies of LLM-generated survey data.
- [Agent
  psychometrics](https://www.okanbulut.com/mirtverse/articles/agent-psychometrics.md):
  Benchmark tasks as items and AI agents as test takers, with
  [`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md).
- [Contributing](https://github.com/okanbulut/mirtverse/issues): Bug
  reports and method requests are welcome.
