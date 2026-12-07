# Launch the classical test theory app

Opens a friendly, step-by-step app for a first look at a test with
classical test theory (CTT). It is meant for learners who are new to R:
Everything runs with clicks, each step explains the idea in plain words,
says what your result means, and shows the R code that produced it. The
steps are:

## Usage

``` r
launch_ctt(data = NULL, ...)

ctt_app(data = NULL)
```

## Arguments

- data:

  optional data frame to start with, for example your own data already
  read into R.

- ...:

  passed to
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html) (e.g.
  `launch.browser`, `port`).

## Value

Runs the app. If you click "Continue in the IRT workbench", the
workbench opens with the scored items when the CTT app closes.

## Details

1.  **Your data**: Load an example or your own file, pick the item
    columns, an answer key, criteria and groups.

2.  **Explore**: Response distributions and descriptive statistics.

3.  **Correlations**: A heat map of polychoric, tetrachoric or Pearson
    correlations, a table of the weakest and strongest item pairs, and
    help to find and reverse negatively worded items.

4.  **Item analysis**: Difficulty, discrimination, alpha if dropped and
    distractor analysis
    ([`ctt_items()`](https://www.okanbulut.com/mirtverse/reference/ctt_items.md)).

5.  **Reliability**: Alpha, KR-20, omega, the standard error of
    measurement and score bands
    ([`ctt_reliability()`](https://www.okanbulut.com/mirtverse/reference/ctt_reliability.md)).

6.  **Split-half**: Split-half reliability and the Spearman-Brown
    formula
    ([`split_half()`](https://www.okanbulut.com/mirtverse/reference/split_half.md),
    [`spearman_brown()`](https://www.okanbulut.com/mirtverse/reference/spearman_brown.md)).

7.  **Validity**: Criterion correlations, correction for attenuation and
    the item validity index
    ([`ctt_validity()`](https://www.okanbulut.com/mirtverse/reference/ctt_validity.md)).

8.  **Fairness**: DIF with Mantel-Haenszel or logistic regression
    ([`ctt_dif()`](https://www.okanbulut.com/mirtverse/reference/ctt_dif.md)).

9.  **Report and next step**: Download an HTML report
    ([`ctt_report()`](https://www.okanbulut.com/mirtverse/reference/ctt_report.md))
    and an R script of the whole analysis, or continue in the IRT
    workbench
    ([`launch_workbench()`](https://www.okanbulut.com/mirtverse/reference/launch_workbench.md))
    with the same items.

The teaching text of each step is kept in Markdown files in the
package's `ctt/teach` folder. To use your own wording, copy that folder,
edit the files and set `options(mirtverse.ctt_teach = "path/to/folder")`
before launching the app.

## See also

The [classical test theory
article](https://www.okanbulut.com/mirtverse/articles/ctt.html) shows
the same analysis in R code.

## Examples

``` r
if (interactive()) {
  launch_ctt()
  launch_ctt(nfc)
}
```
