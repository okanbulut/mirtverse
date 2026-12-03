# Glossary of IRT terms

This page explains the words you will meet in item response theory (IRT)
courses, papers and mirtverse output. Each entry gives a plain-language
definition, then **In R**: The mirtverse or mirt function that computes
or shows it. Function names link to their help pages.

The entries are grouped in the order a course usually meets them, from
the basic ideas to test design. Use the A to Z index below to jump to a
term, or your browser’s search (Ctrl+F or Cmd+F) to find a word.

To try the code, load the package and fit a model to one of the example
datasets that come with mirt:

``` r

library(mirtverse)
mod <- mirt(expand.table(LSAT7), 1)   # five 0/1 items, 2PL model
```

## A to Z index

**A** [Ability](#ability) · [Agent psychometrics](#agent-psychometrics)
· [AIC, BIC and SABIC](#information-criteria) · [Anchor
items](#anchor-items) · [Angoff method](#standard-setting) · [Answer
copying](#answer-copying) · [Attribute hierarchy](#attribute-hierarchy)
· [Automated item generation](#aig) · [Automated
scoring](#automated-scoring) · [Automated test
assembly](#automated-test-assembly) **B** [Beuk
compromise](#standard-setting) · [Bookmark method](#standard-setting)
**C** [Calibration](#calibration) · [Category response
curve](#category-response-curve) · [CFI and TLI](#cfi-tli) · [Classical
test theory](#classical-test-theory) · [Classification
accuracy](#classification-accuracy) · [Classification
consistency](#classification-consistency) · [Computerized adaptive
test](#computerized-adaptive-test) · [Conditional standard
error](#standard-error-of-measurement) · [Convergence](#convergence) ·
[Cross-validation](#cross-validation) · [Cut score](#cut-score) **D**
[Dichotomous item](#dichotomous-item) · [DIF effect
size](#dif-effect-size) · [Differential item functioning](#dif) ·
[Differential scoring](#differential-scoring) ·
[Difficulty](#difficulty) · [Dimensionality](#dimensionality) ·
[Discrimination](#discrimination) **E** [EAP](#eap) · [EM
algorithm](#marginal-maximum-likelihood) · [Embedding](#embedding) ·
[Empirical item curve](#empirical-item-curve) · [Equating](#linking) ·
[Expected score](#expected-score) · [Explanatory IRT](#explanatory-irt)
· [Exposure](#exposure) **F** [Factor score](#person-score) ·
[Feature](#feature) · [Fixed form](#automated-test-assembly) · [Focal
group](#reference-focal-group) **G** [Generalized partial credit
model](#gpcm) · [Graded response model](#graded-response-model) ·
[Guessing](#guessing) **H** [Haebara
method](#characteristic-curve-linking) · [Hallucination](#hallucination)
· [Human-in-the-loop](#human-in-the-loop) **I** [Information
criteria](#information-criteria) · [Item bank](#item-bank) · [Item
characteristic curve](#item-characteristic-curve) · [Item difficulty
(classical)](#p-value) · [Item fit](#item-fit) · [Item
information](#item-information) · [Item model](#item-model) · [Item
parameters](#item-parameters) · [Item response
theory](#item-response-theory) · [Item](#item) · [Item-total
correlation](#item-total-correlation) **K** [Kappa](#kappa) · [Knowledge
graph](#knowledge-graph) · [Knowledge tracing](#knowledge-tracing) **L**
[Large language model](#llm) · [Latent trait](#latent-trait) ·
[Likelihood-ratio test](#likelihood-ratio-test) · [Linking](#linking) ·
[LLTM](#lltm) · [Local dependence](#local-dependence) · [Local
independence](#local-independence) · [Logit](#logit) · [Lower
asymptote](#guessing) **M** [M2](#m2) · [Machine
learning](#machine-learning) · [MAP](#map) · [Marginal maximum
likelihood](#marginal-maximum-likelihood) · [Marginal
reliability](#marginal-reliability) · [Many-facet Rasch
model](#many-facet-rasch) · [Maximum likelihood scoring](#ml-scoring) ·
[Mean-sigma and mean-mean](#moment-linking) · [Model fit](#model-fit) ·
[Modified Angoff method](#standard-setting) · [Multidimensional
IRT](#multidimensional-irt) · [Multistage test](#multistage-test) **N**
[Non-uniform DIF](#uniform-nonuniform-dif) **O** [One-parameter logistic
model](#rasch-model) · [Overfitting](#cross-validation) **P** [Parallel
forms](#parallel-forms) · [Parameter drift](#parameter-drift) · [Person
fit](#person-fit) · [Person score](#person-score) · [Polytomous
item](#polytomous-item) · [Preknowledge](#preknowledge) ·
[PRMSE](#prmse) · [Prompt](#prompt) · [p-value (item)](#p-value) **Q**
[Q-matrix](#q-matrix) · [Q3](#q3) · [Quadratic weighted kappa](#qwk)
**R** [Rapid guessing](#rapid-guessing) · [Rasch model](#rasch-model) ·
[Reference group](#reference-focal-group) ·
[Reliability](#marginal-reliability) · [Response
probability](#response-probability) · [Response time
effort](#response-time-effort) · [RMSEA](#rmsea) **S** [Slope-intercept
form](#slope-intercept) · [Speed](#speed) · [SRMSR](#srmsr) · [Standard
error (of a parameter)](#standard-error) · [Standard error of
judgment](#standard-setting) · [Standard error of
measurement](#standard-error-of-measurement) · [Standard
setting](#standard-setting) · [Stocking-Lord
method](#characteristic-curve-linking) · [Sum score](#sum-score) ·
[S-X2](#s-x2) · [Synthetic respondents](#synthetic-respondents) **T**
[Targeting](#targeting) · [Test characteristic
curve](#test-characteristic-curve) · [Test
information](#test-information) · [Theta](#latent-trait) ·
[Three-parameter logistic model](#three-pl) · [Threshold](#threshold) ·
[Time intensity](#time-intensity) · [Two-parameter logistic
model](#two-pl) **U** [Unidimensionality](#dimensionality) · [Uniform
DIF](#uniform-nonuniform-dif) · [Upper asymptote](#upper-asymptote)
**V** [Validity argument](#validity-argument) **W** [WLE](#wle) ·
[Wright map](#wright-map) **Z** [Zh](#zh)

## The basic ideas

### Item response theory

A family of statistical models that link a person’s answers to test
items with an unobserved trait, such as math ability or anxiety. Each
item gets its own parameters (how hard it is, how well it separates
people), so the model can say how likely any person is to give any
answer. Unlike a sum score, an IRT score accounts for *which* items a
person answered correctly, and its precision can be stated at every
level of the trait.

**In R:**
[`mirt::mirt()`](https://philchalmers.github.io/mirt/reference/mirt.html)
fits the model;
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) lists the
item parameters and
[`interpret()`](https://www.okanbulut.com/mirtverse/reference/interpret.md)
describes the results in sentences.

### Latent trait (theta)

The characteristic a test is meant to measure but that cannot be
observed directly, such as reading ability. It is written with the Greek
letter theta (θ). Theta is usually scaled so that the group the test was
calibrated on has a mean of 0 and a standard deviation of 1, so θ = 1
means “one standard deviation above the average test taker”.

**In R:**
[`fscores()`](https://philchalmers.github.io/mirt/reference/fscores.html)
estimates each person’s theta;
[`augment()`](https://generics.r-lib.org/reference/augment.html) adds
the estimates to your data.

### Ability

The everyday name for the latent trait in achievement tests. On a survey
the same quantity might be called an attitude or a symptom level; the
mathematics is the same.

### Logit

The unit of the theta scale in logistic IRT models. A logit is the
logarithm of the odds of a correct answer. A one-logit gap between a
person’s ability and an item’s difficulty changes the odds of success by
a factor of about 2.7, whatever the starting point.

### Item

One question, task or statement on a test or questionnaire. In R each
item is one column of the response data, and each row is one person.

**In R:**
[`profile_data()`](https://www.okanbulut.com/mirtverse/reference/profile_data.md)
summarises the columns of a dataset;
[`mirt::key2binary()`](https://philchalmers.github.io/mirt/reference/key2binary.html)
turns multiple-choice answers into 0/1 scores.

### Dichotomous item

An item scored in two categories, usually 0 (wrong) and 1 (right).
True/false and scored multiple-choice items are dichotomous.

### Polytomous item

An item with more than two ordered score categories, such as a rating
scale (strongly disagree to strongly agree) or an essay scored 0 to 4.

**In R:** Fit with `itemtype = "graded"` or `"gpcm"` in
[`mirt::mirt()`](https://philchalmers.github.io/mirt/reference/mirt.html).

### Sum score

The number of points a person earns, added up over the items (also
called the raw or number-correct score). It is easy to explain but
treats every item as equally important and gives no item-by-item view of
precision.

**In R:** `rowSums(data)`;
[`mirt::itemstats()`](https://philchalmers.github.io/mirt/reference/itemstats.html)
reports the sum-score distribution.

### Classical test theory

The older framework that IRT builds on. It describes a test with
sum-score statistics such as item p-values, item-total correlations and
coefficient alpha. These statistics depend on the group that took the
test, while IRT item parameters (once on a common scale) do not.

**In R:**
[`mirt::itemstats()`](https://philchalmers.github.io/mirt/reference/itemstats.html);
[`item_table()`](https://www.okanbulut.com/mirtverse/reference/item_table.md)
shows classical and IRT statistics side by side.

### Item p-value (classical difficulty)

The proportion of people who answered an item correctly (or the mean
item score for polytomous items). Despite the name, a *high* p-value
means an *easy* item. It is not the same as the p-value of a
significance test.

**In R:** The `mean` column of
[`item_table()`](https://www.okanbulut.com/mirtverse/reference/item_table.md).

### Item-total correlation

The correlation between an item score and the sum of the other items. It
is the classical index of discrimination: Low or negative values (below
about 0.2) suggest a miskeyed, confusing or off-topic item.

**In R:** The `item_total_r` column of
[`item_table()`](https://www.okanbulut.com/mirtverse/reference/item_table.md).

### Dimensionality and unidimensionality

The number of distinct traits a test measures. Most IRT models used in
practice are *unidimensional*: They assume one trait explains how people
answer. If a math test also measures reading speed, a one-dimensional
model may misfit.

**In R:** Compare `mirt(data, 1)` with `mirt(data, 2)` using
[`anova()`](https://rdrr.io/r/stats/anova.html);
[`select_model()`](https://www.okanbulut.com/mirtverse/reference/select_model.md)
can include a two-factor candidate with `dims = 1:2`.

### Local independence

The assumption that, for people at the same theta, answers to different
items are unrelated: Once ability is known, getting item 3 right tells
you nothing more about item 4. It is what lets the model multiply item
probabilities together. See [local dependence](#local-dependence) for
how it fails.

## Models

### Rasch model (1PL)

The simplest IRT model for 0/1 items. Each item has only a difficulty;
all items are assumed to discriminate equally. Under the Rasch model the
sum score contains all the information about ability, which is why it is
popular for tests that must be scored by hand. The one-parameter
logistic (1PL) model is the same model with the common discrimination
estimated rather than fixed at 1.

**In R:** `mirt(data, 1, itemtype = "Rasch")`.

### Two-parameter logistic model (2PL)

Adds a [discrimination](#discrimination) parameter to each item, so some
items can separate people more sharply than others. The probability of a
correct answer is

``` math
P(\theta) = \frac{1}{1 + e^{-a(\theta - b)}}
```

where *a* is the discrimination and *b* the difficulty.

**In R:** `mirt(data, 1, itemtype = "2PL")` (the default for 0/1 items).

### Three-parameter logistic model (3PL)

Adds a [lower asymptote](#guessing) *g* (often called *c*) for
multiple-choice items, where even very low-ability test takers can guess
right:

``` math
P(\theta) = g + \frac{1 - g}{1 + e^{-a(\theta - b)}}
```

The 3PL needs large samples to estimate well; with fewer than about
1,000 people the guessing parameters are often unstable.

**In R:** `mirt(data, 1, itemtype = "3PL")`.
[`select_model()`](https://www.okanbulut.com/mirtverse/reference/select_model.md)
compares the Rasch, 2PL and 3PL models for you and explains its choice.

### Graded response model

A model for ordered polytomous items, such as rating scales. It models
the probability of scoring *in or above* each category with a 2PL-like
curve, so an item with *k* categories has one discrimination and *k* − 1
[thresholds](#threshold).

**In R:** `mirt(data, 1, itemtype = "graded")`.

### Generalized partial credit model (GPCM)

Another model for ordered categories. It models each step from one
category to the next (from 1 to 2, from 2 to 3) separately. Its step
parameters can be out of order, which can reveal a category that is
rarely the most likely response. The partial credit model is its Rasch
version.

**In R:** `mirt(data, 1, itemtype = "gpcm")` or `itemtype = "Rasch"` for
polytomous data.

### Multidimensional IRT

Models with two or more latent traits, each item loading on one or
several of them. They are used when a test deliberately measures several
skills, or to check whether a single trait is enough.

**In R:** `mirt(data, 2)` for an exploratory two-factor model, or a
[`mirt::mirt.model()`](https://philchalmers.github.io/mirt/reference/mirt.model.html)
specification for a confirmatory structure.

### Knowledge graph

A map of what a test measures: The concepts (skills, attributes,
learning objectives), the relations between them, such as one concept
being a prerequisite of another, and the items that measure each
concept. It makes the claims behind a test explicit, so they can be
drawn, checked and turned into models.

**In R:**
[`mv_kg_build()`](https://www.okanbulut.com/mirtverse/reference/mv_kg_build.md)
or
[`as_mv_kg()`](https://www.okanbulut.com/mirtverse/reference/as_mv_kg.md),
then
[`mv_kg_check()`](https://www.okanbulut.com/mirtverse/reference/mv_kg_check.md)
and [`gg_kg()`](https://www.okanbulut.com/mirtverse/reference/gg_kg.md).

### Q-matrix

A table with one row per item and one column per concept (attribute),
with a 1 where the item needs the concept. It is the core of cognitive
diagnosis models and of confirmatory multidimensional IRT models, where
it says which item loads on which factor.

**In R:**
[`mv_kg_qmatrix()`](https://www.okanbulut.com/mirtverse/reference/mv_kg_qmatrix.md);
[`mv_kg_model()`](https://www.okanbulut.com/mirtverse/reference/mv_kg_model.md)
turns it into a mirt model.

### Attribute hierarchy

Prerequisite relations among the concepts a test measures: A student can
master a concept only after mastering its prerequisites. A hierarchy
rules out some mastery patterns, which makes diagnostic models smaller
and testable.

**In R:**
[`mv_kg_hierarchy()`](https://www.okanbulut.com/mirtverse/reference/mv_kg_hierarchy.md)
lists the patterns a knowledge graph allows.

### Knowledge tracing

Following a student’s mastery of each skill from one practice attempt to
the next. In Bayesian knowledge tracing, each skill is either known or
not known; four probabilities per skill (knowing it at the start,
learning it after an attempt, guessing without knowing it and slipping
while knowing it) turn a sequence of answers into a probability of
mastery after every attempt. Where IRT measures ability at one point in
time, knowledge tracing models learning.

**In R:**
[`mv_kt_fit()`](https://www.okanbulut.com/mirtverse/reference/mv_kt_fit.md);
[`gg_kt()`](https://www.okanbulut.com/mirtverse/reference/gg_kt.md)
draws mastery over time or on a knowledge graph, and
[`mv_kt_prereq()`](https://www.okanbulut.com/mirtverse/reference/mv_kt_prereq.md)
checks a graph’s prerequisites against practice logs.

## Item parameters and curves

### Item parameters

The numbers that describe how an item behaves: Discrimination,
difficulty and, in some models, guessing and an upper asymptote. They
are estimated once, during [calibration](#calibration), and then reused
to score anyone who takes the item.

**In R:** [`tidy()`](https://generics.r-lib.org/reference/tidy.html)
returns one row per parameter;
`coef(mod, IRTpars = TRUE, simplify = TRUE)` is the mirt equivalent.

### Item characteristic curve (ICC)

The S-shaped curve that shows the probability of a correct answer at
every level of theta. It is also called a trace line. The steepness of
the curve is the [discrimination](#discrimination); its location is the
[difficulty](#difficulty).

![Three item characteristic curves: an easy item to the left, a medium
item in the middle, and a hard item to the
right.](glossary_files/figure-html/icc-1.png)

**In R:** `gg_trace(mod)`;
[`mirt::itemplot()`](https://philchalmers.github.io/mirt/reference/itemplot.html)
for one item.

### Difficulty (location, *b*)

The point on the theta scale where the item characteristic curve crosses
a 50% chance of success (for the 2PL and Rasch models). An item with *b*
= 1 is answered correctly by half the people whose ability is one
standard deviation above average. Higher *b* means a harder item. For
polytomous items the location is usually the mean of the
[thresholds](#threshold).

**In R:** The `b` rows of
[`tidy()`](https://generics.r-lib.org/reference/tidy.html), or the
`location` column of
[`item_table()`](https://www.okanbulut.com/mirtverse/reference/item_table.md).

### Discrimination (slope, *a*)

How steeply the item characteristic curve rises: How sharply the item
separates people just below its difficulty from people just above it.
Values around 1 to 2 are typical. Values below about 0.5 mean the item
tells you little about ability; negative values usually mean a miskeyed
item.

![Two curves with the same difficulty: a steep curve with high
discrimination and a flat curve with low
discrimination.](glossary_files/figure-html/discrimination-1.png)

**In R:** The `a` rows of
[`tidy()`](https://generics.r-lib.org/reference/tidy.html), or the
`discrimination` column of
[`item_table()`](https://www.okanbulut.com/mirtverse/reference/item_table.md),
which flags low values.

### Guessing (lower asymptote, *c* or *g*)

The chance that a person with very low ability still answers correctly,
the height of the curve’s left tail. For a four-option multiple-choice
item it is often near 0.20 to 0.25. Only the 3PL and 4PL models estimate
it.

![A 3PL curve that levels off at 0.2 on the left, compared with a 2PL
curve that goes down to
zero.](glossary_files/figure-html/guessing-1.png)

**In R:** The `g` rows of
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) for a 3PL
model.

### Upper asymptote (*u*)

The highest probability of success, even for very able people. It is 1
in most models; the four-parameter (4PL) model estimates it, for example
when able test takers sometimes slip on an item.

**In R:** `itemtype = "4PL"`; the `u` rows of
[`tidy()`](https://generics.r-lib.org/reference/tidy.html).

### Slope-intercept form

The way mirt stores parameters internally: The 2PL is written as 1 /
(1 + exp(−(*a*θ + *d*))), where *d* is an intercept, rather than with
the difficulty *b*. The two are related by *b* = −*d* / *a*.
Multidimensional models are always reported this way, because one
difficulty no longer makes sense.

**In R:** `coef(mod)` gives slope-intercept values,
`coef(mod, IRTpars = TRUE)` the traditional ones;
`tidy(mod, IRTpars = FALSE)` does the same.

### Threshold

For a polytomous item, the point on the theta scale where a person
becomes more likely to score in a higher category than in the one below
(GPCM), or has a 50% chance of scoring in or above a category (graded
model). An item with five categories has four thresholds.

**In R:** The `b1`, `b2`, … rows of
[`tidy()`](https://generics.r-lib.org/reference/tidy.html).

### Category response curve

For a polytomous item, one curve per score category showing how likely
each category is at every theta. Low categories dominate on the left,
high ones on the right. A category that is never the most likely
anywhere may be redundant.

![Category response curves for a four-category item from the Science
data: each category is most likely over a different range of
theta.](glossary_files/figure-html/category-curves-1.png)

**In R:** `gg_trace(mod)` for polytomous items (shown above for the
first item of the `Science` data).

### Expected score

The average score a person at a given theta would get on an item: The
probability of success for a 0/1 item, or the probability-weighted
average category for a polytomous one. Summed over items it gives the
[test characteristic curve](#test-characteristic-curve).

**In R:**
[`mirt::expected.item()`](https://philchalmers.github.io/mirt/reference/expected.item.html);
`gg_trace(mod, type = "expected")`.

### Test characteristic curve (TCC)

The expected sum score at every level of theta, found by adding up the
item curves. It converts between the theta scale and the sum-score
scale, and is the basis of [characteristic-curve
linking](#characteristic-curve-linking).

**In R:**
[`mirt::expected.test()`](https://philchalmers.github.io/mirt/reference/expected.test.html);
`plot(mod, type = "score")`.

## Estimating the model and scoring people

### Calibration

Estimating the item parameters from a sample of responses. A calibration
sample should be large enough for the model (a few hundred people for
the Rasch model, 500 or more for the 2PL, often 1,000 or more for the
3PL) and similar to the people who will take the test.

**In R:**
[`mirt::mirt()`](https://philchalmers.github.io/mirt/reference/mirt.html);
in a pipeline,
[`calibrate()`](https://www.okanbulut.com/mirtverse/reference/calibrate.md).

### Marginal maximum likelihood and the EM algorithm

The standard way of estimating item parameters. It finds the item
parameters that make the observed responses most likely, averaging over
the unknown abilities instead of estimating them at the same time. The
EM (expectation-maximization) algorithm does this in cycles until the
estimates stop changing.

**In R:** The default `method = "EM"` in
[`mirt::mirt()`](https://philchalmers.github.io/mirt/reference/mirt.html).

### Convergence

Whether the estimation algorithm reached a stable solution. A model that
has not converged should not be used: Try more cycles
(`technical = list(NCYCLES = 2000)`), a simpler model or better starting
values.

**In R:** The `converged` column of
[`glance()`](https://generics.r-lib.org/reference/glance.html);
`extract.mirt(mod, "converged")`.

### Standard error (of a parameter)

How uncertain an estimated item parameter is. Small samples, extreme
items and complex models give large standard errors.

**In R:** Fit with `SE = TRUE`, then `tidy(mod, conf.int = TRUE)` adds
the standard errors and confidence limits.

### Person score (ability estimate)

An estimate of a person’s theta from their answers and the item
parameters. mirt calls these factor scores. The main methods differ
mostly for people with very high, very low or very short response
patterns.

**In R:** `fscores(mod, method = "EAP")`;
[`augment()`](https://generics.r-lib.org/reference/augment.html) adds
scores and their standard errors to the data;
[`score_persons()`](https://www.okanbulut.com/mirtverse/reference/score_persons.md)
does it in a pipeline;
[`gg_scores()`](https://www.okanbulut.com/mirtverse/reference/gg_scores.md)
plots their distribution.

### EAP (expected a posteriori)

The average of the possible theta values, weighted by how well each fits
the person’s answers and by a prior distribution (usually standard
normal). It always gives a finite score, even for all-correct patterns,
but pulls scores slightly toward the mean. It is mirt’s default.

**In R:** `fscores(mod, method = "EAP")`.

### MAP (maximum a posteriori)

The single most likely theta once the prior is taken into account.
Similar to EAP, with a little more pull toward the mean.

**In R:** `fscores(mod, method = "MAP")`.

### Maximum likelihood (ML) scoring

The theta that makes the person’s answers most likely, without a prior.
It is unbiased for long tests but gives infinite scores for all-correct
or all-wrong patterns.

**In R:** `fscores(mod, method = "ML")`.

### WLE (weighted likelihood estimate)

A version of ML scoring with a correction that reduces its bias on short
tests and gives finite scores for perfect patterns. Common in
large-scale assessments and Rasch work.

**In R:** `fscores(mod, method = "WLE")`.

## Precision and targeting

### Item information

How much an item reduces uncertainty about theta at each ability level.
An item is most informative near its difficulty, and more discriminating
items give more information. Information is what makes items “work” for
some people and not others: A hard item tells you a lot about strong
students and almost nothing about weak ones.

**In R:** `gg_info(mod, type = "items")`;
[`mirt::iteminfo()`](https://philchalmers.github.io/mirt/reference/iteminfo.html).

### Test information

The sum of the item informations: How precisely the whole test measures
at each theta. A test built to make pass/fail decisions should have its
peak near the [cut score](#cut-score).

### Standard error of measurement (conditional SEM)

How far a person’s estimated theta is likely to be from their true
theta. In IRT it depends on theta: SEM = 1 / √(test information), so it
is smallest where the test has the most information. A standard error of
0.3 means a 95% interval of about ±0.6 around the estimate.

![Test information for the LSAT7 data, peaking below average ability,
with the standard error of measurement rising toward the high end of the
scale.](glossary_files/figure-html/info-1.png)

**In R:** `gg_info(mod)` shows information and SEM together (above, for
the `LSAT7` data); `gg_info(mod, type = "se")` shows the SEM alone. The
standard errors of individual scores come from
`fscores(mod, full.scores.SE = TRUE)` or
[`augment()`](https://generics.r-lib.org/reference/augment.html).

### Marginal reliability

A single summary of precision for a whole population, on the familiar
0-to-1 reliability scale: The share of the variance in theta estimates
that is true differences between people rather than measurement error.
Above 0.90 is excellent, 0.80 good and 0.70 acceptable for most uses.

**In R:** The `reliability` column of
[`glance()`](https://generics.r-lib.org/reference/glance.html);
[`mirt::marginal_rxx()`](https://philchalmers.github.io/mirt/reference/marginal_rxx.html);
[`mirt::empirical_rxx()`](https://philchalmers.github.io/mirt/reference/empirical_rxx.html)
for reliability of the estimated scores.

### Targeting

How well the difficulty of the items matches the ability of the people.
A well-targeted test has items spread where the people are. A test that
is too easy gives little information about the strongest test takers.

**In R:**
[`gg_wright()`](https://www.okanbulut.com/mirtverse/reference/gg_wright.md);
[`interpret()`](https://www.okanbulut.com/mirtverse/reference/interpret.md)
comments on targeting.

### Wright map

A picture that places people (as a histogram) and items (as points) on
the same theta scale, so you can see targeting at a glance. Named after
Benjamin Wright, who popularised it for Rasch measurement.

![Wright map for the LSAT7 data: the person distribution on the left and
the five item locations on the right, mostly below average
ability.](glossary_files/figure-html/wright-1.png)

**In R:** `gg_wright(mod)`.

## Checking the model

### Model fit

How well the model as a whole reproduces the data. In IRT it is usually
judged with limited-information statistics such as [M2](#m2) and the
indices derived from it. Poor fit can come from the wrong model, more
than one dimension, or a few bad items.

**In R:** [`glance()`](https://generics.r-lib.org/reference/glance.html)
reports M2, RMSEA, SRMSR, CFI and TLI in one row;
[`mirt::M2()`](https://philchalmers.github.io/mirt/reference/M2.html)
gives the details.

### M2

A chi-square test of model fit based on the pairs of items (how often
each pair is answered correctly together). With large samples it almost
always rejects, so the effect-size indices below matter more. For
polytomous items mirtverse uses the related C2 statistic.

**In R:** The `M2`, `df` and `p.value` columns of
[`glance()`](https://generics.r-lib.org/reference/glance.html).

### RMSEA

Root mean square error of approximation: Misfit per degree of freedom,
where 0 is perfect. Common guidelines are below 0.05 for close fit and
below 0.08 for reasonable fit. The same index is reported for each item
from the [S-X2](#s-x2) statistic.

**In R:** The `RMSEA` column of
[`glance()`](https://generics.r-lib.org/reference/glance.html) (model)
and of
[`item_table()`](https://www.okanbulut.com/mirtverse/reference/item_table.md)
(items).

### SRMSR

Standardized root mean square residual: The average difference between
the observed and model-implied correlations between items. Values below
about 0.05 indicate good fit.

**In R:** The `SRMSR` column of
[`glance()`](https://generics.r-lib.org/reference/glance.html).

### CFI and TLI

Comparative fit indices that compare the model with a baseline in which
the items are unrelated. Values of 0.95 or above are usually taken as
good fit.

**In R:** The `CFI` and `TLI` columns of
[`glance()`](https://generics.r-lib.org/reference/glance.html).

### Information criteria (AIC, BIC, SABIC)

Numbers for comparing models fitted to the same data: They reward fit
and penalise extra parameters. *Smaller is better*. BIC penalises
complexity more than AIC and tends to choose simpler models; SABIC is in
between.

**In R:** The `AIC`, `BIC` and `SABIC` columns of
[`glance()`](https://generics.r-lib.org/reference/glance.html);
[`select_model()`](https://www.okanbulut.com/mirtverse/reference/select_model.md)
uses BIC by default; `anova(mod1, mod2)`.

### Likelihood-ratio test

A significance test comparing two *nested* models, where one is a
special case of the other (the Rasch model is a 2PL with equal slopes).
A small p-value means the more complex model fits significantly better.

**In R:** `anova(mod_rasch, mod_2pl)`; the `lrt` element of
[`select_model()`](https://www.okanbulut.com/mirtverse/reference/select_model.md).

### Item fit

Whether each item behaves the way the model predicts. A misfitting item
may be poorly written, miskeyed, or measuring something else.

**In R:**
[`item_table()`](https://www.okanbulut.com/mirtverse/reference/item_table.md)
(with a `flag` column),
[`gg_itemfit()`](https://www.okanbulut.com/mirtverse/reference/gg_itemfit.md),
[`mirt::itemfit()`](https://philchalmers.github.io/mirt/reference/itemfit.html);
[`item_card()`](https://www.okanbulut.com/mirtverse/reference/item_card.md)
for one item in depth.

### S-X2

The most widely used item-fit statistic for IRT (Orlando and Thissen).
It groups people by sum score and compares the observed proportion
correct in each group with the model’s prediction. A small p-value
signals misfit; with many items, adjust the p-values for multiple
testing.

**In R:** The `S_X2`, `p.value` and `RMSEA` columns of
[`item_table()`](https://www.okanbulut.com/mirtverse/reference/item_table.md);
[`gg_itemfit()`](https://www.okanbulut.com/mirtverse/reference/gg_itemfit.md)
plots them.

### Empirical item curve

The observed proportion correct in groups of people with similar
ability, plotted over the model’s curve. When the dots follow the line,
the item fits.

**In R:** `gg_empirical(mod, item = 1)`;
`mirt::itemfit(mod, empirical.plot = 1)`.

### Local dependence

When two items are related beyond what the trait explains, breaking
[local independence](#local-independence). Common causes are items that
share a reading passage, items where one answer gives away another, or
near-duplicate wording. It makes the test look more reliable than it is.

**In R:**
[`gg_q3()`](https://www.okanbulut.com/mirtverse/reference/gg_q3.md);
`residuals(mod, type = "Q3")`.

### Q3

Yen’s Q3 statistic: The correlation between two items’ residuals
(observed minus expected score) after the trait is taken out. Pairs
whose Q3 is more than 0.2 above the average Q3 are worth a look.

**In R:** `gg_q3(mod)` draws a heatmap and marks the flagged pairs.

### Person fit

Whether a person’s pattern of answers is consistent with the model, for
example a person who misses easy items but gets hard ones right. Misfit
can mean guessing, cheating, carelessness or a scoring error.

**In R:**
[`mirt::personfit()`](https://philchalmers.github.io/mirt/reference/personfit.html);
[`interpret()`](https://www.okanbulut.com/mirtverse/reference/interpret.md)
reports the share of people flagged.

### Zh (or lz)

The usual person-fit statistic: A standardized log-likelihood of the
person’s answers. Large negative values (below −1.96) flag unusual
patterns.

**In R:** The `Zh` column of `mirt::personfit(mod)`.

## Fairness

### Differential item functioning (DIF)

An item has DIF when people from different groups who have the *same*
ability have different chances of answering it correctly. DIF is not the
same as a group difference in average scores: Groups can truly differ in
ability. DIF means the item itself behaves differently, for example
because of a word that is harder in translation.

**In R:** `dif(data, group = "language")` tests every item and reports
effect sizes;
[`gg_dif()`](https://www.okanbulut.com/mirtverse/reference/gg_dif.md)
plots them;
[`mirt::DIF()`](https://philchalmers.github.io/mirt/reference/DIF.html)
gives more control.

### Reference and focal groups

In a DIF study, the reference group is the comparison group (often the
majority) and the focal group is the one whose fairness is in question.

**In R:** The `reference` and `focal` elements of
[`dif()`](https://www.okanbulut.com/mirtverse/reference/dif.md).

### Uniform and non-uniform DIF

With *uniform* DIF the item is harder for one group at every ability
level (the curves are shifted). With *non-uniform* DIF the gap changes
with ability and the curves can cross, so the item favours one group at
low ability and the other at high ability.

![Two panels: uniform DIF, where the focal group's curve is shifted
right of the reference group's curve; and non-uniform DIF, where the two
curves cross.](glossary_files/figure-html/dif-1.png)

**In R:**
[`dif()`](https://www.okanbulut.com/mirtverse/reference/dif.md) tests
all the item parameters by default, so it finds both kinds; the `uesd`
effect size captures crossing curves.

### DIF effect size

How big the DIF is, in score units, rather than just whether it is
statistically significant. mirtverse reports the expected score
difference between focal and reference group at the same ability,
averaged over the focal group: `esd` is signed (positive means the item
favours the focal group) and `uesd` unsigned. For 0/1 items these are
differences in probability, so 0.05 means five percentage points.

**In R:** The `esd` and `uesd` columns of
[`dif()`](https://www.okanbulut.com/mirtverse/reference/dif.md).

### Anchor items

Items assumed to be free of DIF (in a DIF study) or shared by two forms
(in [linking](#linking)). They hold the scale in place while other items
are compared.

**In R:** The `items` argument of
[`dif()`](https://www.okanbulut.com/mirtverse/reference/dif.md)
(untested items act as anchors);
[`link_to_bank()`](https://www.okanbulut.com/mirtverse/reference/link_to_bank.md)
finds the anchors shared with a bank.

## Scales, linking and item banks

### Linking and equating

Putting results from different test forms or administrations on the same
theta scale. Each calibration sets its own zero point (the mean of its
sample), so parameters from two calibrations cannot be compared until
they are linked through common [anchor items](#anchor-items) or common
people. Equating is linking strict enough that scores on the forms can
be used interchangeably.

**In R:**
[`link_to_bank()`](https://www.okanbulut.com/mirtverse/reference/link_to_bank.md);
[`mirt::multipleGroup()`](https://philchalmers.github.io/mirt/reference/multipleGroup.html)
for concurrent calibration.

### Characteristic-curve linking (Stocking-Lord and Haebara)

Methods that find the linear transformation (θ on the bank scale = A ×
θ + B) that makes the anchor items’ curves from the new calibration
match their bank curves. Stocking-Lord matches the [test characteristic
curve](#test-characteristic-curve); Haebara matches each item curve.

**In R:** `link_to_bank(p, bank, method = "stocking-lord")` (the
default) or `method = "haebara"`.

### Mean-sigma and mean-mean linking

Simpler linking methods that set A and B from the means and standard
deviations of the anchor items’ difficulties (mean-sigma) or the means
of their difficulties and discriminations (mean-mean).

**In R:** `link_to_bank(p, bank, method = "mean-sigma")`.

### Item bank

A collection of calibrated items on one common scale, with their
parameters, content codes and history, from which tests are built.

**In R:**
[`mv_bank()`](https://www.okanbulut.com/mirtverse/reference/mv_bank.md)
starts a bank,
[`bank_items()`](https://www.okanbulut.com/mirtverse/reference/bank_items.md)
adds items,
[`monitor_bank()`](https://www.okanbulut.com/mirtverse/reference/monitor_bank.md)
checks its health over time and
[`retire_items()`](https://www.okanbulut.com/mirtverse/reference/retire_items.md)
takes items out.

### Parameter drift

When an item’s parameters change over time, for example because it has
leaked or the curriculum has changed. Drifting items should not be used
as anchors.

**In R:**
[`check_security()`](https://www.okanbulut.com/mirtverse/reference/check_security.md)
flags drift against the bank.

## Making decisions with scores

### Cut score

The score that separates two decisions or performance levels, such as
pass and fail, or “basic” and “proficient”. It can be set on the theta
scale or on the sum-score scale.

**In R:**
[`set_cuts()`](https://www.okanbulut.com/mirtverse/reference/set_cuts.md).

### Standard setting (Bookmark and Angoff)

Structured procedures in which a panel of experts decides where cut
scores should be. In the *Bookmark* method panelists page through the
items ordered from easiest to hardest and place a bookmark where a
just-qualified person would stop succeeding. In the *Angoff* method
panelists estimate, item by item, the probability that a just-qualified
person would answer correctly. The *modified Angoff* method repeats the
ratings over rounds, with discussion and impact data in between; the
*Yes/No* variant asks only whether the just-qualified person would
answer correctly. The standard error of judgment (SEJ) shows how much
the cut depends on who sat on the panel. The *Beuk compromise* checks an
Angoff cut against the data: It balances the panel’s cut with the pass
rate the panel expects.

**In R:**
[`rating_sheet()`](https://www.okanbulut.com/mirtverse/reference/rating_sheet.md)
makes the panel’s form,
[`item_map()`](https://www.okanbulut.com/mirtverse/reference/item_map.md)
builds the ordered item booklet for a Bookmark panel, and
[`set_standards()`](https://www.okanbulut.com/mirtverse/reference/set_standards.md)
turns each round’s ratings into cuts. See the [standard
setting](https://www.okanbulut.com/mirtverse/articles/standard-setting.md)
article.

### Response probability (RP)

The chance of success used to place items on the scale for a Bookmark
booklet. With RP67, each item is located where a person has a
two-in-three chance of answering correctly.

**In R:** The `rp` argument of
[`item_map()`](https://www.okanbulut.com/mirtverse/reference/item_map.md)
(0.67 by default).

### Classification accuracy

The probability that a person is put in the category their *true*
ability belongs to. Errors are most likely for people near the cut,
which is why a test should be most precise there.

![Probability of passing as a function of true ability for a cut at
theta = 0.5: it rises steeply around the cut, so people near the cut are
the most likely to be
misclassified.](glossary_files/figure-html/accuracy-1.png)

**In R:**
[`set_cuts()`](https://www.okanbulut.com/mirtverse/reference/set_cuts.md)
reports it overall and by cut, with false positive and false negative
rates.

### Classification consistency

The probability that two parallel administrations of the test would put
a person in the same category. A test can be consistent without being
accurate, but not the other way round.

**In R:**
[`set_cuts()`](https://www.okanbulut.com/mirtverse/reference/set_cuts.md).

### Kappa

Cohen’s kappa is agreement corrected for chance: 0 means no better than
chance, 1 means perfect agreement. It is reported with classification
consistency.

**In R:**
[`set_cuts()`](https://www.okanbulut.com/mirtverse/reference/set_cuts.md).

## Building tests

### Automated test assembly

Choosing items from a bank by optimisation so that a fixed form meets
its blueprint (so many algebra items, so many geometry items), keeps
apart *enemy items* that give each other away, and is as informative as
possible where it matters, such as at the cut score.

**In R:**
[`assemble_forms()`](https://www.okanbulut.com/mirtverse/reference/assemble_forms.md),
with the blueprint from
[`set_blueprint()`](https://www.okanbulut.com/mirtverse/reference/set_blueprint.md).

### Parallel forms

Two or more test forms with different items but nearly the same [test
information](#test-information) and content, so it should not matter
which one a person takes.

**In R:** `assemble_forms(p, n_forms = 2)` builds them and checks that
their information agrees.

### Computerized adaptive test (CAT)

A test that picks each next item for the person taking it, usually the
item with the most information at their current ability estimate. CATs
reach the same precision as a fixed form with far fewer items, but need
a large, well-calibrated bank.

**In R:**
[`simulate_cat()`](https://www.okanbulut.com/mirtverse/reference/simulate_cat.md)
shows how long, precise and secure a CAT from your bank would be; the
mirtCAT package runs real ones.

### Multistage test (MST)

A test that adapts between blocks of items (modules) instead of after
every item: Everyone starts with the same routing module, then moves to
an easier or harder module depending on their score.

**In R:**
[`assemble_mst()`](https://www.okanbulut.com/mirtverse/reference/assemble_mst.md).

### Exposure

The share of test takers who see an item. Items with high exposure are
more likely to be shared or memorised. CATs need exposure control
because the best items would otherwise be given to everyone.

**In R:**
[`simulate_cat()`](https://www.okanbulut.com/mirtverse/reference/simulate_cat.md)
reports exposure (use `randomesque` to spread it);
[`monitor_bank()`](https://www.okanbulut.com/mirtverse/reference/monitor_bank.md)
tracks it over time.

## Response times

### Time intensity

How long an item typically takes, on a log-seconds scale: The
response-time counterpart of difficulty. In van der Linden’s lognormal
model it is written β (beta).

**In R:**
[`fit_rt()`](https://www.okanbulut.com/mirtverse/reference/fit_rt.md);
see the [response times
article](https://www.okanbulut.com/mirtverse/articles/response-times.md).

### Speed

A person’s working pace, the response-time counterpart of ability
(written τ, tau). Speed and ability are separate traits, though they are
often correlated.

**In R:**
[`fit_rt()`](https://www.okanbulut.com/mirtverse/reference/fit_rt.md)
estimates each person’s speed and its correlation with ability.

### Rapid guessing

Answering so quickly that the person cannot have read the item, a sign
of low effort. Rapid guesses are usually flagged with a time threshold,
such as 10% of the item’s average time.

**In R:** `fit_rt(mod, rt, flag_method = "nt10")`.

### Response time effort (RTE)

The share of a person’s responses that are *not* rapid guesses. People
with low RTE (often below 0.90) may have scores that understate their
ability.

**In R:** The `rte` column of `fit_rt()$persons`;
`autoplot(fit, type = "rte")` plots it.

## Open-ended responses and security

### Quadratic weighted kappa (QWK)

Agreement between two raters (two humans, or a human and a machine) on
an ordered score scale. Disagreements count more the further apart the
scores are. Values of 0.70 or above are a common minimum for automated
scoring.

**In R:**
[`score_open()`](https://www.okanbulut.com/mirtverse/reference/score_open.md)
checks machine scores against human scores with QWK before they are
used.

### Preknowledge

When test takers have seen some items before the test, so they do much
better on those items than their ability on the others would predict.

**In R:** `check_security(p, leaked = c(...))`.

### Answer copying

Pairs of test takers who share many more identical *wrong* answers than
their scores would lead you to expect. A flag is evidence for an
investigation, not proof.

**In R:**
[`check_security()`](https://www.okanbulut.com/mirtverse/reference/check_security.md).

## AI in measurement

These terms come up when artificial intelligence (AI) and machine
learning meet testing. The [AI
Hub](https://www.okanbulut.com/mirtverse/articles/ai-hub.md) collects
mirtverse’s AI material, and the [translation
table](https://www.okanbulut.com/mirtverse/articles/ai-translation.md)
maps many more machine learning words to the psychometric ideas closest
to them.

### Machine learning

Methods that learn a rule for predicting an outcome from data, judged by
how well they predict new cases rather than by whether their parameters
mean something. A logistic regression of item scores on ability is
already a small machine learning model; IRT adds the claim that the
latent trait is what is being measured.

**In R:** `score_open(p, responses, scorer = fit)` accepts any trained
model with a [`predict()`](https://rdrr.io/r/stats/predict.html) method.

### Feature

A measured property of a case that a model uses to predict something.
For an item, features might be its word count, readability or the number
of steps it takes; for an essay, its length or vocabulary. Features play
the role that covariates play in an explanatory IRT model.

### Overfitting and cross-validation

A model *overfits* when it learns the noise in its training data and
predicts new data worse than it predicted the old. *Cross-validation*
estimates accuracy honestly by fitting on part of the data and checking
on the rest, much as a calibration sample and a validation sample are
kept apart.

### Embedding

A long vector of numbers that a language model uses to represent a word,
sentence or response, placed so that texts with similar meaning sit
close together. Embeddings can serve as features for scoring responses
or predicting item difficulty.

### Large language model (LLM)

A neural network trained on very large amounts of text to predict the
next word, which lets it write, summarize, answer and score text when
given instructions. Claude and GPT are examples. Its output varies from
run to run and can be wrong, so every use in testing needs checks.

**In R:**
[`generate_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md),
[`verify_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md),
[`score_open()`](https://www.okanbulut.com/mirtverse/reference/score_open.md)
and
[`mv_ask()`](https://www.okanbulut.com/mirtverse/reference/mv_ask.md)
can use an LLM set up with
[`mv_ask_setup()`](https://www.okanbulut.com/mirtverse/reference/mv_ask_setup.md).

### Prompt

The instructions and context given to a large language model, such as a
blueprint cell and an item-writing style guide, or a rubric and a
student response. Small changes in a prompt can change the output, so
prompts are part of the method and should be reported.

### Hallucination

Fluent output from a language model that is false: An invented fact, a
wrong key, a citation that does not exist. In item writing it shows up
as items with no correct option or two correct options.

**In R:**
[`verify_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md)
has a second model answer each item without the key and flags
disagreements.

### Human-in-the-loop

A design in which people review, correct or approve what an AI system
produces before it counts, such as content experts reviewing generated
items or human raters scoring responses the engine is unsure about.

**In R:** `review_packet(p, ai_screen = TRUE)` and the low-confidence
route in
[`score_open()`](https://www.okanbulut.com/mirtverse/reference/score_open.md).

### Automatic item generation (AIG)

Producing many test items from a model of the item rather than writing
each one by hand. Classical AIG uses item models with variable parts;
newer approaches use language models. Either way, generated items still
need review and calibration.

**In R:**
[`generate_items()`](https://www.okanbulut.com/mirtverse/reference/generate_items.md).

### Item model

A template for a family of items: A parent item with elements that can
vary (numbers, names, contexts) and rules that keep each variant
correct. Items from one model are *isomorphs*, and often, but not
always, have similar difficulty.

**In R:**
[`item_model()`](https://www.okanbulut.com/mirtverse/reference/item_model.md),
[`generate_isomorphs()`](https://www.okanbulut.com/mirtverse/reference/generate_isomorphs.md)
and
[`calibrate_families()`](https://www.okanbulut.com/mirtverse/reference/calibrate_families.md).

### Automated scoring

Scoring constructed responses, such as essays or short answers, with a
computer model trained or instructed to match human raters. It is judged
against human scores with agreement statistics such as [QWK](#qwk) and
[PRMSE](#prmse), overall and within subgroups.

**In R:**
[`score_open()`](https://www.okanbulut.com/mirtverse/reference/score_open.md).

### Differential scoring

An automated scorer that gives one group of test takers lower (or
higher) scores than human raters give the same answers. It is checked by
comparing machine and human scores within groups, among responses that
people scored the same, so that bias in the scorer is not confused with
a real difference between the groups.

**In R:**
[`ai_audit()`](https://www.okanbulut.com/mirtverse/reference/ai_audit.md)
with `group`.

### Validity argument

A structured case that test scores support their intended interpretation
and use (Kane, 2013). It links the claims (the scores follow the rubric,
generalize over occasions, reflect the construct, and support the
decisions made with them) to the evidence for each, and to the threats
against them. An AI component adds threats to every link.

**In R:**
[`validity_argument()`](https://www.okanbulut.com/mirtverse/reference/validity_argument.md),
with the evidence from
[`ai_audit()`](https://www.okanbulut.com/mirtverse/reference/ai_audit.md).

### PRMSE

Proportional reduction in mean squared error: How much of the variance
of the *true* human score a machine score explains, after allowing for
the disagreement between human raters. Unlike agreement with one rater,
it does not penalize a machine for the noise in human scores.

### Linear logistic test model (LLTM)

A Rasch model in which each item’s difficulty is a weighted sum of item
features, such as the cognitive operations the item needs. It is the
psychometric ancestor of predicting item difficulty from item text.

### Explanatory IRT

An item response model that explains responses with properties of the
items, the persons or both, instead of giving every item and person its
own free parameter (De Boeck & Wilson, 2004). The LLTM is the best-known
case. Because explanatory models are generalized linear mixed models,
they can also be fitted with general mixed-model software.

**In R:** The eirm package,
[`mixedmirt()`](https://philchalmers.github.io/mirt/reference/mixedmirt.html)
in mirt,
[`predict_difficulty()`](https://www.okanbulut.com/mirtverse/reference/predict_difficulty.md),
[`rater_facets()`](https://www.okanbulut.com/mirtverse/reference/rater_facets.md)
and
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md).

### Many-facet Rasch model

A Rasch model with more than persons and items: Each further *facet*,
most often the rater, gets its own parameter on the same scale. A
rater’s *severity* says how many logits lower a person scores with that
rater than with an average one. An automated scorer can be treated as
one more rater and compared with the human raters.

**In R:**
[`rater_facets()`](https://www.okanbulut.com/mirtverse/reference/rater_facets.md);
[`scoring_shift()`](https://www.okanbulut.com/mirtverse/reference/scoring_shift.md)
shows what machine scores do to item thresholds and test scores.

### Synthetic respondents

Answers to a survey or test generated by a language model that is asked
to respond as a described person would. They are only useful if they
look like real respondents: In where they land in the real population
(*Overlap*) and in how the items relate to each other (*Structure*), not
only in their means.

**In R:**
[`simulate_llm_respondents()`](https://www.okanbulut.com/mirtverse/reference/simulate_llm_respondents.md),
[`compare_synthetic()`](https://www.okanbulut.com/mirtverse/reference/compare_synthetic.md),
[`synthetic_coverage()`](https://www.okanbulut.com/mirtverse/reference/synthetic_coverage.md)
and
[`gg_coverage()`](https://www.okanbulut.com/mirtverse/reference/gg_coverage.md).
See [Checking synthetic
respondents](https://www.okanbulut.com/mirtverse/articles/synthetic-coverage.md).

### Agent psychometrics

Measuring AI agents the way a test measures people: Benchmark tasks are
the items and agents are the test takers. An explanatory item response
model splits each agent’s ability into what its language model and its
scaffold (the software around the model) contribute, and puts agents and
tasks on one scale.

**In R:**
[`measure_agents()`](https://www.okanbulut.com/mirtverse/reference/measure_agents.md),
[`agent_cat()`](https://www.okanbulut.com/mirtverse/reference/agent_cat.md)
and
[`gg_agents()`](https://www.okanbulut.com/mirtverse/reference/gg_agents.md).
See [Agent
psychometrics](https://www.okanbulut.com/mirtverse/articles/agent-psychometrics.md).

## Where to go next

- The
  [tutorial](https://www.okanbulut.com/mirtverse/articles/mirtverse.md)
  walks through a complete analysis using most of these terms.
- The [teaching
  labs](https://www.okanbulut.com/mirtverse/articles/teaching-labs.md)
  let you practise the decisions behind them on a realistic exam.
- The [AI Hub](https://www.okanbulut.com/mirtverse/articles/ai-hub.md)
  shows where AI fits in the measurement workflow and what to read next.
- `interpret(mod)` explains a fitted model in sentences, and
  `item_card(mod, 1)` shows everything about one item on a single card.
