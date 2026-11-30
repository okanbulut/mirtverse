# Standard setting: Angoff, modified Angoff, Yes/No and Bookmark

Turns a standard-setting panel's judgments into cut scores, one round at
a time, and adopts them as the pipeline's cuts with
[`set_cuts()`](https://www.okanbulut.com/mirtverse/reference/set_cuts.md).
Each call records a round, so the panel can see feedback, discuss and
rate again; the latest round gives the cuts.

## Usage

``` r
set_standards(
  p,
  ratings,
  method = c("angoff", "modified_angoff", "yes_no", "bookmark"),
  round = NULL,
  labels = NULL,
  scale = NULL,
  rp = 0.67,
  rp_rule = c("fixed", "guessing"),
  guess = NULL,
  bookmark_cut = c("before", "at", "midpoint"),
  center = NULL,
  adjust = 0,
  pass_rates = NULL,
  compromise = c("none", "beuk"),
  form = NULL,
  theta = NULL
)
```

## Arguments

- p:

  a calibrated pipeline from
  [`calibrate()`](https://www.okanbulut.com/mirtverse/reference/calibrate.md).

- ratings:

  the panel's judgments for this round. For the Angoff methods, a data
  frame with columns `panelist`, `item` and `rating`, and optionally
  `cut` (number or label of the cut, when there is more than one) and
  `table`; or a matrix with one row per panelist and one column per item
  (named as the items), for one cut. Ratings are probabilities, or
  percentages from 0 to 100 when all items are dichotomous. For the
  Bookmark method, a data frame with columns `panelist` and `page`, and
  optionally `cut` and `table`; or a matrix of pages with one row per
  panelist and one column per cut.
  [`rating_sheet()`](https://www.okanbulut.com/mirtverse/reference/rating_sheet.md)
  makes an empty form.

- method:

  `"angoff"`, `"modified_angoff"`, `"yes_no"` or `"bookmark"`.

- round:

  the round number. Defaults to the next round; giving the number of an
  earlier round replaces it.

- labels:

  names of the categories, one more than the number of cuts.

- scale:

  the scale on which the cuts are adopted in
  [`set_cuts()`](https://www.okanbulut.com/mirtverse/reference/set_cuts.md):
  Defaults to `"raw"` for the Angoff methods and `"theta"` for Bookmark.

- rp, rp_rule, guess:

  the response probability of the ordered item booklet (Bookmark),
  passed to
  [`item_map()`](https://www.okanbulut.com/mirtverse/reference/item_map.md):
  `rp` is the target success probability (two thirds by default; 0.50 is
  also common), and `rp_rule = "guessing"` adjusts it for items a test
  taker can guess.

- bookmark_cut:

  where a bookmark puts the cut: `"before"`, `"at"` or `"midpoint"` (see
  Details).

- center:

  how panelists' cuts are combined: `"mean"` (the default for the Angoff
  methods) or `"median"` (the default for Bookmark).

- adjust:

  number of SEJs added to the panel's cut before it is adopted, for
  example `-1`. Defaults to 0.

- pass_rates:

  optional expected pass rates for the Beuk compromise (Angoff methods):
  A data frame with columns `panelist` and `pass_rate` (proportion or
  percentage), and `cut` when there is more than one; or a numeric
  vector named by panelist. A `pass_rate` column in `ratings` (on any
  row of the panelist and cut) works too.

- compromise:

  `"none"` (adopt the panel's cut) or `"beuk"` (adopt the Beuk
  compromise).

- form:

  optional fixed form number from
  [`assemble_forms()`](https://www.okanbulut.com/mirtverse/reference/assemble_forms.md).

- theta:

  optional population of abilities for the impact and decision quality
  (defaults to the calibration sample's EAP estimates).

## Value

The pipeline with `p$standards`: A list with `panel` (the panel's cut,
spread and SEJ for each round and cut), `panelists` (every panelist's
cut in every round), `impact` (share of test takers in each category,
overall and by group, for each round), `feedback` (item feedback for the
Angoff methods, latest round), `reliability` (ICCs for the Angoff
methods) and, with expected pass rates, `beuk` (the Beuk compromise for
each round and cut) and `score_curve` (pass rate by summed score); and
`p$cuts` from
[`set_cuts()`](https://www.okanbulut.com/mirtverse/reference/set_cuts.md).

## Details

The methods:

- `"angoff"`: The original Angoff (1971) method. For each item, each
  panelist estimates the probability that a borderline (minimally
  competent) candidate answers correctly, or the percentage of 100 such
  candidates who would. A panelist's cut is the sum of the ratings (the
  borderline candidate's expected score), and the panel's cut is the
  mean. One round, with no feedback between rounds.

- `"modified_angoff"`: The same ratings over two or more rounds. After
  each round, `p$standards$feedback` lists the items to discuss (largest
  disagreement first), with the panel's mean rating next to the model's
  probability for a candidate at the panel's cut and the observed
  proportion correct; `p$standards$impact` gives the share of test
  takers in each category. Panelists then discuss and rate again.

- `"yes_no"`: Impara and Plake's (1997) Yes/No variant: Each rating is 1
  (the borderline candidate would answer correctly) or 0. For polytomous
  items the rating is the whole-number score the borderline candidate
  would reach.

- `"bookmark"`: The Bookmark method (Mitzel et al., 2001). Panelists
  page through the ordered item booklet from
  [`item_map()`](https://www.okanbulut.com/mirtverse/reference/item_map.md)
  and place a bookmark on the first page that a borderline candidate
  would not master with probability `rp`. The cut is the location of the
  page before the bookmark (`bookmark_cut = "before"`), of the
  bookmarked page (`"at"`), or midway between them (`"midpoint"`). The
  panel's cut is the median. The response probability can be changed to
  match the test format, for example `rp = 0.5`, or adjusted for
  guessing with `rp_rule = "guessing"` (see
  [`item_map()`](https://www.okanbulut.com/mirtverse/reference/item_map.md)).
  Use the same booklet the panel saw.

The Beuk (1984) compromise is a reality check for the Angoff methods,
which use no test-taker data: Panelists also estimate the pass rate they
expect (the share of test takers at or above the cut), in `pass_rates`
or a `pass_rate` column of `ratings`. A line through the panel's mean
cut and mean expected pass rate, with slope the ratio of the standard
deviations of the expected pass rates and the cuts, meets the curve of
pass rates by cut (from the observed summed scores, or the model's score
distribution when responses are missing or a form is used). The summed
score where they meet is the Beuk compromise, in `p$standards$beuk` next
to the panel's cut and the pass rate at it. It is reported every round;
with `compromise = "beuk"` it is also the adopted cut. A large gap
between the panel's expected pass rate and the pass rate at its cut is
flagged (`pass_rate_gap`).

For Angoff ratings of a polytomous item, the rating is the expected item
score of the borderline candidate, between 0 and the maximum score (the
extended Angoff method).

Every round reports, for each cut, the panel's cut on both scales
(Angoff cuts are summed on the raw-score scale and converted to ability
through the test characteristic curve; Bookmark cuts go the other way),
the spread of panelists' cuts, and the standard error of judgment (SEJ):
The standard deviation of panelists' cuts over the square root of their
number, or of table cuts when `ratings` has a `table` column (tables are
the independent units when a panel works in small groups). For a median
the SEJ is multiplied by 1.253. `adjust` moves the adopted cut by that
many SEJs; some programmes set the cut one SEJ below the panel's
recommendation (`adjust = -1`). For Angoff ratings each round also gives
the panel's reliability, Shrout and Fleiss's (1979) ICC(2,1) and
ICC(2,k) over items.

The checks, added to the cut-score stage (thresholds from
[`mv_rules()`](https://www.okanbulut.com/mirtverse/reference/mv_rules.md)):

- `panel_agreement` (info): The panelists' cuts have a standard
  deviation (in ability units) above `panel_sd`.

- `cut_sej` (review): The SEJ is more than `cut_se_ratio` times the
  standard error of measurement at the cut. Cohen, Kane and
  Crooks (1999) suggest an SEJ no larger than half the SEM; a larger or
  more experienced panel helps.

- `rater_consistency` (info): An Angoff panelist whose ratings correlate
  less than `rater_cor` with the model's item probabilities at the
  panelist's own cut: The panelist's ratings do not follow the items'
  difficulty (van der Linden, 1982).

- `cut_order` (review): A panelist's cuts are not in increasing order.

- `pass_rate_gap` (info): With expected pass rates, the panel's mean
  expected pass rate and the pass rate at its cut differ by more than
  `pass_rate_gap`.

Plus the decision-quality checks of
[`set_cuts()`](https://www.okanbulut.com/mirtverse/reference/set_cuts.md)
for the adopted cuts.

## References

Beuk, C. H. (1984). A method for reaching a compromise between absolute
and relative standards in examinations. *Journal of Educational
Measurement, 21*(2), 147-152.

Angoff, W. H. (1971). Scales, norms, and equivalent scores. In R. L.
Thorndike (Ed.), *Educational measurement* (2nd ed., pp. 508-600).
American Council on Education.

Cohen, A. S., Kane, M. T., & Crooks, T. J. (1999). A generalized
examinee-centered method for setting standards on achievement tests.
*Applied Measurement in Education, 12*(4), 343-366.

Impara, J. C., & Plake, B. S. (1997). Standard setting: An alternative
approach. *Journal of Educational Measurement, 34*(4), 353-366.

Mitzel, H. C., Lewis, D. M., Patz, R. J., & Green, D. R. (2001). The
Bookmark procedure: Psychological perspectives. In G. J. Cizek (Ed.),
*Setting performance standards* (pp. 249-281). Erlbaum.

Shrout, P. E., & Fleiss, J. L. (1979). Intraclass correlations: Uses in
assessing rater reliability. *Psychological Bulletin, 86*(2), 420-428.

van der Linden, W. J. (1982). A latent trait method for determining
intrajudge inconsistency in the Angoff and Nedelsky techniques of
standard setting. *Journal of Educational Measurement, 19*(4), 295-308.

## See also

[`rating_sheet()`](https://www.okanbulut.com/mirtverse/reference/rating_sheet.md)
for an empty rating form,
[`item_map()`](https://www.okanbulut.com/mirtverse/reference/item_map.md)
for the ordered item booklet,
[`gg_standards()`](https://www.okanbulut.com/mirtverse/reference/gg_standards.md)
to plot the rounds.

## Examples

``` r
# \donttest{
p <- add_responses(mv_pipeline(), certexam, items = 3:34, key = certexam_key)
p <- calibrate(drop_items(p, "Q14"), model = "2PL")

# Modified Angoff: Six panelists rate every item, in two rounds
set.seed(1)
r1 <- rating_sheet(p, panelists = 6, labels = c("Fail", "Pass"))
r1$rating <- round(runif(nrow(r1), 0.4, 0.9), 2)
p <- set_standards(p, r1, method = "modified_angoff", labels = c("Fail", "Pass"))
#> Warning: Cut scores is running with 1 review open flag(s) from earlier stages:
#>   #2 [review] local_dependence: Q21 & Q22 (Q3 = 0.27)
#> Flags only warn because strict = FALSE. See flags(p).
p$standards$feedback         # items to discuss before round 2
#> # A tibble: 31 × 9
#>      cut label item  max_score mean_rating sd_rating model_at_cut observed
#>    <int> <chr> <chr>     <int>       <dbl>     <dbl>        <dbl>    <dbl>
#>  1     1 Pass  Q07           1       0.667     0.187        0.870    0.747
#>  2     1 Pass  Q26           1       0.582     0.178        0.636    0.428
#>  3     1 Pass  Q10           1       0.693     0.170        0.613    0.499
#>  4     1 Pass  Q31           1       0.662     0.164        0.940    0.768
#>  5     1 Pass  Q24           1       0.617     0.162        0.811    0.632
#>  6     1 Pass  Q11           1       0.693     0.162        0.985    0.918
#>  7     1 Pass  Q29           1       0.702     0.159        0.427    0.318
#>  8     1 Pass  Q25           1       0.605     0.155        0.496    0.39 
#>  9     1 Pass  Q04           1       0.643     0.151        0.429    0.338
#> 10     1 Pass  Q17           1       0.647     0.148        0.978    0.921
#> # ℹ 21 more rows
#> # ℹ 1 more variable: gap <dbl>
r2 <- r1
r2$rating <- (r1$rating + 0.6) / 2   # ratings move toward consensus
# Beuk reality check: Each panelist's expected pass rate (%)
expected <- c("1" = 70, "2" = 60, "3" = 75, "4" = 65, "5" = 55, "6" = 70)
p <- set_standards(p, r2, method = "modified_angoff", labels = c("Fail", "Pass"),
                   pass_rates = expected)
#> Warning: Cut scores is running with 1 review open flag(s) from earlier stages:
#>   #2 [review] local_dependence: Q21 & Q22 (Q3 = 0.27)
#> Flags only warn because strict = FALSE. See flags(p).
p$standards$panel
#> # A tibble: 2 × 13
#>   round method     cut label     n   raw theta sd_raw sd_theta sej_raw sej_theta
#>   <int> <chr>    <int> <chr> <int> <dbl> <dbl>  <dbl>    <dbl>   <dbl>     <dbl>
#> 1     1 modifie…     1 Pass      6  20.4 0.606  0.297   0.0593  0.121     0.0242
#> 2     2 modifie…     1 Pass      6  19.5 0.434  0.148   0.0284  0.0606    0.0116
#> # ℹ 2 more variables: sem <dbl>, adopted <dbl>
p$standards$beuk
#> # A tibble: 1 × 12
#>   round   cut mean_cut mean_pass_rate sd_cut sd_pass_rate pass_rate_at_cut
#>   <int> <int>    <dbl>          <dbl>  <dbl>        <dbl>            <dbl>
#> 1     2     1     19.5          0.658  0.148       0.0736            0.336
#> # ℹ 5 more variables: beuk_raw <dbl>, beuk_theta <dbl>, beuk_pass_rate <dbl>,
#> #   source <chr>, label <chr>
gg_standards(p, type = "beuk")

gg_standards(p)


# Bookmark: Pages from the ordered item booklet
item_map(p)
#> # A tibble: 31 × 5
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
#> # ℹ 21 more rows
bm <- data.frame(panelist = 1:6, page = c(14, 16, 15, 18, 13, 16))
p <- set_standards(p, bm, method = "bookmark", labels = c("Fail", "Pass"))
#> Warning: Cut scores is running with 1 review open flag(s) from earlier stages:
#>   #2 [review] local_dependence: Q21 & Q22 (Q3 = 0.27)
#> Flags only warn because strict = FALSE. See flags(p).
p$cuts$table
#> # A tibble: 1 × 5
#>     cut label theta   raw   sem
#>   <int> <chr> <dbl> <dbl> <dbl>
#> 1     1 Pass  0.434  19.5 0.435
# }
```
