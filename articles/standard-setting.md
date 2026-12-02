# Standard setting: Angoff, Bookmark and the Beuk check

A cut score turns a test score into a decision: Pass or fail, proficient
or not. Where the cut goes is a judgment about what performance is good
enough, so it is made by a panel of people who know the content and the
candidates. **Standard setting** is the family of structured procedures
that make that judgment defensible.

mirtverse runs the two most widely used families of methods on a
calibrated IRT model, one round at a time:

| Method | What each panelist gives | How a panelist’s cut is found | Panel’s cut |
|----|----|----|----|
| **Angoff** | For every item, the probability (or the percentage of 100) that a borderline candidate answers correctly | Sum of the ratings, converted to ability through the test characteristic curve | Mean |
| **Modified Angoff** | The same, in two or more rounds with discussion and data in between | As Angoff | Mean of the last round |
| **Yes/No** | For every item, 1 if a borderline candidate would answer correctly, 0 if not | Number of yeses | Mean |
| **Bookmark** | One page in the ordered item booklet: The first item a borderline candidate would not master | Location of the item before the bookmark | Median |

Every round reports the panel’s cut on both the ability and the
summed-score scale, how far apart the panelists are, the **standard
error of judgment** (SEJ), the **impact** (how many candidates would
pass), and flags for the problems a facilitator should raise with the
panel. The latest round becomes the pipeline’s cut, with classification
accuracy and consistency from
[`set_cuts()`](https://www.okanbulut.com/mirtverse/reference/set_cuts.md).

The functions:

- [`rating_sheet()`](https://www.okanbulut.com/mirtverse/reference/rating_sheet.md):
  A blank form for the panel.
- [`item_map()`](https://www.okanbulut.com/mirtverse/reference/item_map.md):
  The ordered item booklet for a Bookmark panel.
- [`set_standards()`](https://www.okanbulut.com/mirtverse/reference/set_standards.md):
  One round of ratings in, cuts and feedback out.
- [`gg_standards()`](https://www.okanbulut.com/mirtverse/reference/gg_standards.md):
  The rounds, or the Beuk check, in one picture.

## The test and the panel

Standard setting needs a calibrated test. We use the `certexam` data, a
simulated 32-item certification exam, calibrated with a 2PL model after
dropping the miskeyed item Q14 (the [assessment
pipeline](https://www.okanbulut.com/mirtverse/articles/assessment-pipeline.md)
article shows how that problem is found).

``` r

library(mirtverse)
#> Loading required package: mirt
#> Loading required package: stats4
#> Loading required package: lattice
p <- mv_pipeline("Certification exam", verbose = FALSE)
p <- add_responses(p, certexam, items = 3:34, key = certexam_key, group = "language")
p <- drop_items(p, "Q14", note = "Key confirmed wrong")
p <- calibrate(p, model = "2PL")
```

[`rating_sheet()`](https://www.okanbulut.com/mirtverse/reference/rating_sheet.md)
makes the form the panelists fill in: One row per panelist and item,
with an empty `rating` column and a `pass_rate` column for the Beuk
check. Write it to a spreadsheet, hand it out, and read it back after
each round.

``` r

sheet <- rating_sheet(p, panelists = 8, labels = c("Fail", "Pass"))
head(sheet)
#>   panelist  cut item max_score rating pass_rate
#> 1        1 Pass  Q01         1     NA        NA
#> 2        1 Pass  Q02         1     NA        NA
#> 3        1 Pass  Q03         1     NA        NA
#> 4        1 Pass  Q04         1     NA        NA
#> 5        1 Pass  Q05         1     NA        NA
#> 6        1 Pass  Q06         1     NA        NA
# write.csv(sheet, "angoff-round-1.csv", row.names = FALSE)
# sheet <- read.csv("angoff-round-1.csv")
```

In this article a simulated panel fills in the sheet. Each of eight
panelists has their own idea of the borderline candidate (an ability
around 0.3) and rates each item by the model’s probability for that
candidate, with some noise. Real panelists are noisier, which is exactly
what the feedback is for.

``` r

expected_at <- function(theta) vapply(seq_len(mirt::extract.mirt(p$model, "nitems")),
  function(j) mirt::expected.item(mirt::extract.item(p$model, j), theta), numeric(1))
panel_rates <- function(borderline, noise) {
  r <- unlist(lapply(borderline, expected_at))
  pmin(pmax(round(r + rnorm(length(r), 0, noise), 2), 0.05), 0.95)
}
set.seed(2026)
borderline <- rnorm(8, 0.3, 0.45)
```

## Angoff, round 1

``` r

sheet$rating <- panel_rates(borderline, 0.15)
p <- set_standards(p, sheet, method = "modified_angoff", labels = c("Fail", "Pass"))
p$standards$panel[, c("round", "n", "raw", "theta", "sd_theta", "sej_raw", "sej_theta", "sem")]
#> # A tibble: 1 × 8
#>   round     n   raw   theta sd_theta sej_raw sej_theta   sem
#>   <int> <int> <dbl>   <dbl>    <dbl>   <dbl>     <dbl> <dbl>
#> 1     1     8  17.0 -0.0186    0.414   0.814     0.145 0.414
```

The panel’s cut is the mean of the panelists’ summed ratings, on the
summed-score scale (`raw`), and the same cut on the ability scale
(`theta`) through the test characteristic curve. The **SEJ** is the
standard deviation of the panelists’ cuts over the square root of their
number: How much the cut would move with another panel of the same size.
A common rule of thumb is that the SEJ should be no more than half the
standard error of measurement (SEM) at the cut. If panelists work at
tables, add a `table` column and the SEJ is computed from the table
cuts, which are the independent units.

Each panelist’s own cut, and how well their ratings follow item
difficulty (`consistency`, the correlation between their ratings and the
model’s probabilities at their cut):

``` r

p$standards$panelists[, c("panelist", "raw", "theta", "consistency")]
#> # A tibble: 8 × 4
#>   panelist   raw   theta consistency
#>   <chr>    <dbl>   <dbl>       <dbl>
#> 1 1         20.2  0.575        0.819
#> 2 2         14.6 -0.442        0.890
#> 3 3         18.7  0.290        0.788
#> 4 4         18.6  0.273        0.800
#> 5 5         17.4  0.0560       0.901
#> 6 6         13.1 -0.704        0.888
#> 7 7         16.4 -0.127        0.860
#> 8 8         17.0 -0.0175       0.917
```

The panel’s reliability over items, Shrout and Fleiss’s ICC for one
rater and for the panel as a whole:

``` r

p$standards$reliability
#> # A tibble: 1 × 5
#>   round   cut label icc_single icc_panel
#>   <int> <int> <chr>      <dbl>     <dbl>
#> 1     1     1 Pass       0.674     0.943
```

The flags collect what a facilitator should raise before the next round:

``` r

flags(p, stage = "cuts")[, c("check", "target", "value", "rule")]
#> # A tibble: 1 × 4
#>   check         target       value                       rule       
#>   <chr>         <chr>        <chr>                       <chr>      
#> 1 cut_precision cut 1 (Pass) SEM = 0.41 at theta = -0.02 SEM <= 0.35
```

## Feedback and round 2 (modified Angoff)

The original Angoff method stops after one round. In the modified
method, the panel discusses the items it disagrees on most before rating
again. `p$standards$feedback` lists them in that order, with the panel’s
mean rating next to what the model gives a candidate at the panel’s cut
(`model_at_cut`) and the observed proportion correct:

``` r

head(p$standards$feedback[, c("item", "mean_rating", "sd_rating", "model_at_cut", "observed")], 8)
#> # A tibble: 8 × 5
#>   item  mean_rating sd_rating model_at_cut observed
#>   <chr>       <dbl>     <dbl>        <dbl>    <dbl>
#> 1 Q19         0.521     0.278        0.481    0.484
#> 2 Q12         0.255     0.198        0.254    0.263
#> 3 Q07         0.798     0.186        0.783    0.747
#> 4 Q32         0.252     0.183        0.191    0.202
#> 5 Q29         0.271     0.181        0.283    0.318
#> 6 Q18         0.386     0.175        0.364    0.398
#> 7 Q02         0.556     0.168        0.582    0.567
#> 8 Q05         0.636     0.167        0.656    0.629
```

Impact data tell the panel how many candidates their cut would pass,
overall and by group:

``` r

p$standards$impact
#> # A tibble: 6 × 4
#>   round group   category share
#>   <int> <chr>   <chr>    <dbl>
#> 1     1 All     Fail     0.534
#> 2     1 All     Pass     0.466
#> 3     1 English Fail     0.472
#> 4     1 English Pass     0.528
#> 5     1 French  Fail     0.638
#> 6     1 French  Pass     0.362
```

After the discussion the panelists move closer together and rate again.
The next call is round 2:

``` r

sheet$rating <- panel_rates(0.3 + (borderline - 0.3) / 3, 0.08)
p <- set_standards(p, sheet, method = "modified_angoff")
p$standards$panel[, c("round", "raw", "theta", "sd_theta", "sej_theta", "sem")]
#> # A tibble: 2 × 6
#>   round   raw   theta sd_theta sej_theta   sem
#>   <int> <dbl>   <dbl>    <dbl>     <dbl> <dbl>
#> 1     1  17.0 -0.0186    0.414    0.145  0.414
#> 2     2  18.3  0.211     0.156    0.0552 0.423
gg_standards(p)
```

![](standard-setting_files/figure-html/unnamed-chunk-11-1.png)

Each grey point is a panelist; the blue diamond is the panel’s cut, with
a band of two SEJs. Rounds that work show the points closing in and the
band narrowing.

Some programmes set the final cut one SEJ below the panel’s
recommendation, to give borderline candidates the benefit of the doubt.
`adjust = -1` does that; the panel’s cut stays in `raw` and `theta`, and
the adopted cut is in `adopted`.

## The Beuk check

The Angoff methods use no candidate data, and panels often set cuts that
fail far more candidates than they expect. The **Beuk compromise**
(Beuk, 1984) is a reality check. Each panelist also writes down the pass
rate they expect, in the `pass_rate` column (on any one of their rows)
or in `pass_rates`. A line through the panel’s mean cut and mean
expected pass rate, with a slope equal to the ratio of the standard
deviations of the two, meets the curve of observed pass rates by cut.
Where they meet is the compromise: A panel that expects more candidates
to pass than the data allow gives way on both, a lower cut and a lower
pass rate, in proportion to how much the panelists varied on each.

``` r

expected <- c("1" = 55, "2" = 50, "3" = 60, "4" = 45, "5" = 55, "6" = 50, "7" = 60, "8" = 50)
p <- set_standards(p, sheet, method = "modified_angoff", round = 2, pass_rates = expected)
p$standards$beuk[, c("mean_cut", "mean_pass_rate", "pass_rate_at_cut", "beuk_raw", "beuk_pass_rate")]
#> # A tibble: 1 × 5
#>   mean_cut mean_pass_rate pass_rate_at_cut beuk_raw beuk_pass_rate
#>      <dbl>          <dbl>            <dbl>    <dbl>          <dbl>
#> 1     18.3          0.531            0.408     17.3          0.472
gg_standards(p, type = "beuk")
```

![](standard-setting_files/figure-html/unnamed-chunk-12-1.png)

The panel expected about half the candidates to pass, but only 41% pass
at its cut. The compromise lowers the cut to 17.3, where 47% pass. A gap
of more than 15 percentage points between expectation and data raises a
`pass_rate_gap` flag. The Beuk cut is reported, not adopted: Show it to
the panel before the final vote, and adopt it with `compromise = "beuk"`
only if the panel agrees.

## Yes/No ratings

The Yes/No method (Impara & Plake, 1997) asks an easier question: Would
a borderline candidate answer this item correctly? Ratings are 0 or 1,
and a panelist’s cut is the number of yeses.

``` r

yes_no <- sheet
yes_no$rating <- as.numeric(panel_rates(borderline, 0.15) >= 0.5)
q <- set_standards(p, yes_no, method = "yes_no", labels = c("Fail", "Pass"))
yn <- q$standards$panel
yn[yn$method == "yes_no", c("round", "method", "raw", "theta", "sej_raw")]
#> # A tibble: 1 × 5
#>   round method   raw     theta sej_raw
#>   <int> <chr>  <dbl>     <dbl>   <dbl>
#> 1     3 yes_no  17.1 -0.000496    1.19
```

The Yes/No round is added to the same study as the Angoff rounds, so the
table above filters it. Yes/No cuts can be more extreme than probability
ratings when most items are easy or most are hard for the borderline
candidate, because each rating rounds a probability to 0 or 1.

## Bookmark

The Bookmark method (Mitzel et al., 2001) puts the items in order of
difficulty, in an **ordered item booklet**. Each item’s place is the
ability at which a candidate has a fixed probability, the **response
probability** (RP), of answering it correctly; two thirds is the usual
choice.

``` r

head(item_map(p), 10)
#> # A tibble: 10 × 5
#>     page item  category    rp  theta
#>    <int> <chr>    <int> <dbl>  <dbl>
#>  1     1 Q17          1  0.67 -1.82 
#>  2     2 Q11          1  0.67 -1.60 
#>  3     3 Q22          1  0.67 -1.21 
#>  4     4 Q09          1  0.67 -1.18 
#>  5     5 Q21          1  0.67 -1.05 
#>  6     6 Q15          1  0.67 -0.699
#>  7     7 Q27          1  0.67 -0.644
#>  8     8 Q31          1  0.67 -0.630
#>  9     9 Q07          1  0.67 -0.592
#> 10    10 Q20          1  0.67 -0.299
```

Panelists page through the booklet and place a bookmark on the first
page a borderline candidate would not master. With the default
`bookmark_cut = "before"`, a panelist’s cut is the location of the page
before the bookmark; `"at"` uses the bookmarked page and `"midpoint"`
the point between them. The panel’s cut is the median.

``` r

bookmarks <- data.frame(panelist = 1:8, page = c(14, 15, 13, 15, 16, 14, 15, 14))
b <- set_standards(p, bookmarks, method = "bookmark", labels = c("Fail", "Pass"))
b$standards$panel[, c("method", "raw", "theta", "sd_theta", "sej_theta")]
#> # A tibble: 1 × 5
#>   method     raw theta sd_theta sej_theta
#>   <chr>    <dbl> <dbl>    <dbl>     <dbl>
#> 1 bookmark  18.2 0.193    0.204    0.0902
```

### Adjusting the response probability

The response probability changes where every item sits, and so where a
bookmark puts the cut. It should suit the test:

- **A different RP for every item** (`rp = 0.5`, for example): Some
  programmes use 0.50, which places items at their difficulty; others
  use 0.67 or higher for a stricter idea of mastery.
- **An RP adjusted for guessing** (`rp_rule = "guessing"`): On a
  multiple-choice item, a candidate who knows nothing still answers
  correctly by chance. The target becomes `g + (1 - g) * rp`, so the RP
  is the probability of success above chance. `g` is the item’s guessing
  parameter in a 3PL model; for a 2PL model fitted to four-option items,
  give the chance level with `guess = 0.25`.

``` r

at <- function(m) round(m$theta[match(c("Q17", "Q20", "Q05", "Q29"), m$item)], 2)
data.frame(item = c("Q17", "Q20", "Q05", "Q29"),
           rp_067 = at(item_map(p, rp = 0.67)),
           rp_050 = at(item_map(p, rp = 0.50)),
           rp_067_above_chance = at(item_map(p, rp = 0.67, rp_rule = "guessing", guess = 0.25)))
#>   item rp_067 rp_050 rp_067_above_chance
#> 1  Q17  -1.82  -2.37               -1.50
#> 2  Q20  -0.30  -0.75               -0.04
#> 3  Q05   0.04  -0.63                0.42
#> 4  Q29   1.59   0.90                1.99
```

A lower RP moves every item down the ability scale, and the guessing
rule moves them up. The same bookmarks therefore give different cuts:

``` r

b50 <- set_standards(p, bookmarks, method = "bookmark", rp = 0.5, labels = c("Fail", "Pass"))
bg <- set_standards(p, bookmarks, method = "bookmark", rp = 0.67, rp_rule = "guessing",
                    guess = 0.25, labels = c("Fail", "Pass"))
data.frame(rule = c("RP 0.67", "RP 0.50", "RP 0.67 above chance"),
           theta = c(b$standards$panel$theta, b50$standards$panel$theta, bg$standards$panel$theta),
           raw = c(b$standards$panel$raw, b50$standards$panel$raw, bg$standards$panel$raw))
#>                   rule      theta      raw
#> 1              RP 0.67  0.1925541 18.19316
#> 2              RP 0.50 -0.4662891 14.47930
#> 3 RP 0.67 above chance  0.5776003 20.22091
```

Choose the RP before the meeting, explain it to the panel when they
learn the method, and use the same booklet they saw.

## More than one cut

For several performance levels, give one label more than the number of
cuts. On the Angoff sheet each panelist rates every item once for each
cut; for Bookmark, each panelist places one bookmark per cut (a matrix
with one column per cut works too).

``` r

levels3 <- c("Below basic", "Basic", "Proficient")
two <- data.frame(panelist = rep(1:8, 2), cut = rep(levels3[-1], each = 8),
                  page = c(c(6, 7, 6, 8, 7, 6, 7, 7), c(14, 15, 13, 15, 16, 14, 15, 14)))
m <- set_standards(p, two, method = "bookmark", labels = levels3)
m$cuts$table
#> # A tibble: 2 × 5
#>     cut label       theta   raw   sem
#>   <int> <chr>       <dbl> <dbl> <dbl>
#> 1     1 Basic      -0.699  13.2 0.408
#> 2     2 Proficient  0.193  18.2 0.422
m$standards$impact[m$standards$impact$group == "All", ]
#> # A tibble: 3 × 4
#>   round group category    share
#>   <int> <chr> <chr>       <dbl>
#> 1     1 All   Below basic 0.222
#> 2     1 All   Basic       0.398
#> 3     1 All   Proficient  0.38
```

## From panel to decision

Each round’s cut becomes the pipeline’s cut, so classification accuracy
and consistency follow automatically:

``` r

p$cuts$summary
#> # A tibble: 1 × 3
#>   accuracy consistency kappa
#>      <dbl>       <dbl> <dbl>
#> 1    0.873       0.821 0.620
```

[`pipeline_report()`](https://www.okanbulut.com/mirtverse/reference/pipeline_report.md)
adds a *Standard setting* section to the technical report: Every round’s
cuts, SEJ and reliability, the Beuk check and the impact. `p$code` keeps
the calls that reproduce the study.

## Without code: The workbench

The workbench
([`launch_workbench()`](https://www.okanbulut.com/mirtverse/reference/launch_workbench.md))
has a **Standard setting** tab for the facilitator. It works on the
calibrated pipeline from the Pipeline tab:

1.  Choose the method and the performance levels, and download a blank
    rating sheet.
2.  Upload the panel’s filled-in sheet (CSV or Excel) and run the round.
3.  Read the panel’s cuts, the items to discuss, the Beuk check and the
    impact, then upload the next round’s sheet.

For Bookmark, the tab shows the ordered item booklet and lets you set
the response probability and the guessing rule.

## Good practice

- Describe the borderline candidate with the panel before anyone rates.
- Train the panel on a few practice items, and tell them what the
  response probability means.
- Report the SEJ with every cut, and the number of panelists.
- Keep the discussion and impact data in the record: They are part of
  the validity evidence for the cut.
- A cut is a policy decision. The methods structure the judgment; they
  do not replace it.

## References

Angoff, W. H. (1971). Scales, norms, and equivalent scores. In R. L.
Thorndike (Ed.), *Educational measurement* (2nd ed., pp. 508-600).
American Council on Education.

Beuk, C. H. (1984). A method for reaching a compromise between absolute
and relative standards in examinations. *Journal of Educational
Measurement, 21*(2), 147-152.

Cizek, G. J., & Bunch, M. B. (2007). *Standard setting: A guide to
establishing and evaluating performance standards on tests*. Sage.

Cohen, A. S., Kane, M. T., & Crooks, T. J. (1999). A generalized
examinee-centered method for setting standards on achievement tests.
*Applied Measurement in Education, 12*(4), 343-366.

Impara, J. C., & Plake, B. S. (1997). Standard setting: An alternative
approach. *Journal of Educational Measurement, 34*(4), 353-366.

Mitzel, H. C., Lewis, D. M., Patz, R. J., & Green, D. R. (2001). The
Bookmark procedure: Psychological perspectives. In G. J. Cizek (Ed.),
*Setting performance standards* (pp. 249-281). Erlbaum.

Shrout, P. E., & Fleiss, J. L. (1979). Intraclass correlations: Uses in
assessing rater reliability. *Psychological Bulletin, 86*(2), 420-428.
