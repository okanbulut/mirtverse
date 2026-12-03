# Gallery

Each figure below is made by the code above it, with data that ships
with mirt or mirtverse. Every plot is a ggplot2 object, so you can
change its theme, labels and colours with ordinary ggplot2 code.

``` r

library(mirtverse)
data <- expand.table(LSAT7)
mod <- mirt(data, 1, itemtype = "2PL", verbose = FALSE)
```

## Outputs to share

These run in a browser with nothing installed.

| Output | Made with | Example |
|----|----|----|
| Interactive results dashboard | [`mv_dashboard()`](https://www.okanbulut.com/mirtverse/reference/mv_dashboard.md), [`export_dashboard()`](https://www.okanbulut.com/mirtverse/reference/export_dashboard.md) | [Open the live dashboard](https://www.okanbulut.com/mirtverse/dashboard/sat12-demo.md) |
| Printable cheat sheet | Two pages, by task | [PDF](https://www.okanbulut.com/mirtverse/cheatsheet/mirtverse-cheatsheet.pdf) |
| Interactive teaching labs | [`run_lab()`](https://www.okanbulut.com/mirtverse/reference/run_lab.md) | [Teaching labs](https://www.okanbulut.com/mirtverse/articles/teaching-labs.md) |
| Online book | Worked examples and exercises | [Read the book](https://www.okanbulut.com/mirtverse/book/index.md) |

[![The dashboard’s summary
panel.](../dashboard/summary.png)](https://www.okanbulut.com/mirtverse/dashboard/sat12-demo.md)

## Choosing a model

[`select_model()`](https://www.okanbulut.com/mirtverse/reference/select_model.md)
compares candidate models and explains its choice.

``` r

sel <- select_model(data)
autoplot(sel)
```

![](gallery_files/figure-html/select-model-1.png)

## Item curves

``` r

gg_trace(mod)
```

![](gallery_files/figure-html/trace-1.png)

## Test and item information

``` r

gg_info(mod)
```

![](gallery_files/figure-html/info-1.png)

``` r

gg_info(mod, type = "items")
```

![](gallery_files/figure-html/info-items-1.png)

## Wright map

People and items on one scale.

``` r

gg_wright(mod)
```

![](gallery_files/figure-html/wright-1.png)

## Item fit

``` r

gg_itemfit(mod)
```

![](gallery_files/figure-html/itemfit-1.png)

## Observed versus expected

``` r

gg_empirical(mod, item = 3)
```

![](gallery_files/figure-html/empirical-1.png)

## Local dependence

``` r

gg_q3(mod)
```

![](gallery_files/figure-html/q3-1.png)

## Score distribution

``` r

gg_scores(mod)
```

![](gallery_files/figure-html/scores-1.png)

## Item health card

A one-page summary of a single item for review meetings, with a
traffic-light status.

``` r

sci <- mirt(Science, 1, verbose = FALSE)
item_card(sci, "Work")
```

![](gallery_files/figure-html/item-card-1.png)

## Differential item functioning

``` r

set.seed(1)
a <- matrix(rlnorm(8, 0.2, 0.3)); d <- matrix(rnorm(8))
d2 <- d; d2[1] <- d2[1] - 1
dif_data <- rbind(simdata(a, d, 400, itemtype = "2PL"),
                  simdata(a, d2, 400, itemtype = "2PL"))
res <- dif(dif_data, group = rep(c("F", "M"), each = 400))
gg_dif(res)
```

![](gallery_files/figure-html/dif-1.png)

## Response times

``` r

sim <- sim_rt(N = 500, J = 10, rapid = 0.05, seed = 1)
rt_mod <- mirt(sim$responses, 1, verbose = FALSE)
fit <- fit_rt(rt_mod, sim$rt)
autoplot(fit)
```

![](gallery_files/figure-html/rt-1.png)

## Figures from the newer tools

These figures need longer examples, so they are shown where each tool is
explained.

| Figure | Made with | See it in |
|----|----|----|
| Panelists’ cuts by round, and the Beuk compromise | [`gg_standards()`](https://www.okanbulut.com/mirtverse/reference/gg_standards.md) | [Standard setting](https://www.okanbulut.com/mirtverse/articles/standard-setting.md) |
| Coverage strip: Where synthetic respondents land among real ones | [`gg_coverage()`](https://www.okanbulut.com/mirtverse/reference/gg_coverage.md) of [`synthetic_coverage()`](https://www.okanbulut.com/mirtverse/reference/synthetic_coverage.md) | [Checking synthetic respondents](https://www.okanbulut.com/mirtverse/articles/synthetic-coverage.md) |
| A knowledge graph of concepts, prerequisites and items, and its fit | [`gg_kg()`](https://www.okanbulut.com/mirtverse/reference/gg_kg.md), [`gg_kg_fit()`](https://www.okanbulut.com/mirtverse/reference/gg_kg_fit.md) | [Book: Knowledge graphs and IRT](https://www.okanbulut.com/mirtverse/book/knowledge-graphs.md) |
| Mastery over practice, by skill, by student and on the graph | [`gg_kt()`](https://www.okanbulut.com/mirtverse/reference/gg_kt.md) | [Book: Knowledge tracing](https://www.okanbulut.com/mirtverse/book/knowledge-tracing.md) |
| AI agents and benchmark tasks on one scale | [`gg_agents()`](https://www.okanbulut.com/mirtverse/reference/gg_agents.md) | [Agent psychometrics](https://www.okanbulut.com/mirtverse/articles/agent-psychometrics.md) |
| Human and AI raters on one Wright map, and how machine scores shift item thresholds | [`gg_wright()`](https://www.okanbulut.com/mirtverse/reference/gg_wright.md) of [`rater_facets()`](https://www.okanbulut.com/mirtverse/reference/rater_facets.md) and [`scoring_shift()`](https://www.okanbulut.com/mirtverse/reference/scoring_shift.md) | [Book: Automated scoring](https://www.okanbulut.com/mirtverse/book/auto-scoring.md) |
| Machine-human agreement, and an AI audit | [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) of [`agreement_report()`](https://www.okanbulut.com/mirtverse/reference/agreement_report.md) and [`ai_audit()`](https://www.okanbulut.com/mirtverse/reference/ai_audit.md) | [Book: Validity, fairness and governance of AI](https://www.okanbulut.com/mirtverse/book/ai-validity.md) |
| Item families after a field test | [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) of [`calibrate_families()`](https://www.okanbulut.com/mirtverse/reference/calibrate_families.md) | [Book: Generating items](https://www.okanbulut.com/mirtverse/book/aig.md) |

## Teaching labs

The labs run in RStudio’s viewer or a browser. See [Teaching
labs](https://www.okanbulut.com/mirtverse/articles/teaching-labs.md) for
all twelve.

![A decision screen from Lab 2.](figures/lab-decisions.png)

A decision screen from Lab 2.
