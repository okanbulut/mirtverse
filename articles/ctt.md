# Classical test theory with mirtverse

Classical test theory (CTT) starts from one simple idea: An observed
score is a true score plus error, X = T + E. Everything in this article
follows from it. Item analysis asks which items carry the true score
well, reliability asks how much of the score’s variance is true-score
variance, and validity asks whether the true score relates to what it
should.

CTT is the natural first step with any new test. It needs no model
fitting, it runs in seconds, and it catches most data problems (a wrong
key, a reverse-worded item, an item nobody understood) before they
distort an IRT analysis. The functions here all start with `ctt_` and
take the same input, so one object carries you through the whole
analysis.

``` r

library(mirtverse)
#> Loading required package: mirt
#> Loading required package: stats4
#> Loading required package: lattice
```

Prefer clicking?
[`launch_ctt()`](https://www.okanbulut.com/mirtverse/reference/launch_ctt.md)
opens an app that walks through every step below, explains each idea in
plain words, and shows the same code. It is a good first stop for
students who are new to R.

## The data

The examples use the Need for Cognition (NFC) scale: 16 items answered
on a 7-point scale by 1,209 adults, with three criterion measures (Grass
et al., 2019). Need for Cognition is the tendency to engage in and enjoy
effortful thinking. Ten of the items are worded the other way round (“I
only think as hard as I have to”), so they have to be reversed before
scoring. `nfc_key` marks them with `-1`.

[`ctt_data()`](https://www.okanbulut.com/mirtverse/reference/ctt_data.md)
collects the item columns, reverses the right items and keeps the
criterion and group columns for later:

``` r

x <- ctt_data(nfc, items = sprintf("nfc%02d", 1:16), reverse = nfc_key,
              criteria = c("action_orientation", "effortful_control", "self_control"),
              groups = "sex")
x
#> CTT data: 1209 people, 16 polytomous items (scores 1 to 7)
#> Missing item responses: 0.0%
#> Reverse-keyed: nfc04, nfc06, nfc07, nfc08, nfc09, nfc10, nfc11, nfc12, nfc15, nfc16 
#> Criteria: action_orientation, effortful_control, self_control 
#> Groups: sex
```

For multiple-choice tests, give the answer key instead:
`ctt_data(SAT12, key = ..., missing = 8)` scores the items 0/1 and keeps
the raw answers for the distractor analysis.

## Explore the answers

``` r

ctt_describe(x)
#> Items
#>  variable    n missing mean   sd median min max  skew kurtosis
#>     nfc01 1209       0 5.54 1.19      6   1   7 -1.18     1.56
#>     nfc02 1209       0 4.94 1.39      5   1   7 -0.49    -0.31
#>     nfc03 1209       0 4.44 1.40      5   1   7 -0.32    -0.48
#>     nfc04 1209       0 5.53 1.47      6   1   7 -1.16     0.68
#>     nfc05 1209       0 5.82 1.23      6   1   7 -1.33     2.09
#>     nfc06 1209       0 4.25 1.50      4   1   7 -0.24    -0.60
#>     nfc07 1209       0 5.30 1.32      6   1   7 -0.79     0.20
#>     nfc08 1209       0 4.66 1.55      5   1   7 -0.40    -0.65
#>     nfc09 1209       0 5.55 1.52      6   1   7 -1.03     0.32
#>     nfc10 1209       0 4.84 1.52      5   1   7 -0.61    -0.30
#>     nfc11 1209       0 5.25 1.45      6   1   7 -0.72    -0.15
#>     nfc12 1209       0 5.55 1.40      6   1   7 -0.93     0.18
#>     nfc13 1209       0 4.10 1.42      4   1   7 -0.13    -0.54
#>     nfc14 1209       0 3.57 1.47      4   1   7  0.11    -0.50
#>     nfc15 1209       0 5.75 1.34      6   1   7 -1.25     1.23
#>     nfc16 1209       0 5.52 1.40      6   1   7 -1.06     0.77
#> 
#> Other variables
#>            variable    n missing mean    sd median min max  skew kurtosis
#>  action_orientation 1209       0 9.84  4.96      9   0  24  0.33    -0.40
#>   effortful_control 1209       0 6.84 13.97      7 -45  57 -0.08     0.27
#>        self_control 1209       0 0.12  8.36      0 -22  24  0.06    -0.26
```

A response plot shows at a glance whether people used the whole scale
and whether some items pile up at one end:

``` r

gg_responses(x)
```

![](ctt_files/figure-html/unnamed-chunk-5-1.png)

## Do the items hang together?

Items meant to measure one trait should correlate positively. For rating
scales, polychoric correlations (tetrachoric for 0/1 items) estimate the
correlation between the traits behind the answers. Before reversing, the
negatively worded items show up in red:

``` r

gg_cormat(ctt_data(nfc, items = sprintf("nfc%02d", 1:16)))
```

![](ctt_files/figure-html/unnamed-chunk-6-1.png)

After reversing, every correlation is positive:

``` r

r <- ctt_cor(x)
interpret(r)
#> Correlations
#> ------------
#> * These are polychoric correlations between 16 items. Their average is 0.33,
#>   and they range from 0.13 to 0.75. 
#> * Polychoric correlations estimate how strongly the traits behind the answers
#>   are related, so they are usually a little higher than Pearson correlations
#>   of the raw scores. 
#> 
#> Direction
#> ---------
#> * All correlations are positive, so the items point in the same direction.
```

## Item analysis

``` r

it <- ctt_items(x)
it
#> Classical item analysis: 16 items, 1209 complete cases, alpha = 0.870
#> Flag: item-rest correlation below 0.2
#> 
#>   item    n  mean    sd difficulty   rit   rir   uli alpha_if_dropped flag
#>  nfc01 1209 5.535 1.189      0.756 0.641 0.583 0.283            0.860     
#>  nfc02 1209 4.945 1.390      0.657 0.664 0.598 0.361            0.859     
#>  nfc03 1209 4.436 1.397      0.573 0.588 0.512 0.331            0.863     
#>  nfc04 1209 5.527 1.473      0.754 0.517 0.428 0.308            0.867     
#>  nfc05 1209 5.819 1.227      0.803 0.537 0.466 0.245            0.865     
#>  nfc06 1209 4.255 1.500      0.542 0.417 0.316 0.244            0.872     
#>  nfc07 1209 5.299 1.318      0.717 0.718 0.664 0.358            0.856     
#>  nfc08 1209 4.660 1.555      0.610 0.647 0.570 0.411            0.860     
#>  nfc09 1209 5.549 1.515      0.758 0.576 0.492 0.335            0.864     
#>  nfc10 1209 4.837 1.525      0.640 0.587 0.503 0.340            0.863     
#>  nfc11 1209 5.255 1.448      0.709 0.648 0.577 0.375            0.860     
#>  nfc12 1209 5.554 1.399      0.759 0.584 0.507 0.312            0.863     
#>  nfc13 1209 4.104 1.421      0.517 0.613 0.538 0.355            0.861     
#>  nfc14 1209 3.571 1.472      0.428 0.544 0.459 0.336            0.865     
#>  nfc15 1209 5.753 1.345      0.792 0.546 0.468 0.274            0.865     
#>  nfc16 1209 5.524 1.402      0.754 0.540 0.459 0.290            0.865
```

**Difficulty** is the proportion correct for 0/1 items, and the mean on
a 0 to 1 scale for rating items. **Discrimination** is the item-rest
correlation (`rir`): Do people who score high on the other items also
score high on this one? Many authors flag items below .20. `uli`
compares the top and bottom 27% of people, and `alpha_if_dropped` shows
what would happen to alpha without the item.

``` r

gg_dd(it)
```

![](ctt_files/figure-html/unnamed-chunk-9-1.png)

``` r

interpret(it)
#> Difficulty
#> ----------
#> * For these rating-scale items, difficulty is the mean score on a 0 to 1
#>   scale. Higher values mean people tend to agree more. It ranges from 0.43
#>   (nfc14) to 0.80 (nfc05). 
#> 
#> Discrimination
#> --------------
#> * The item-rest correlation asks: Do people who score high on the other items
#>   also score high on this one? Values range from 0.32 to 0.66; nfc07
#>   discriminates best (0.66). 
#> * No item falls below the flag level of 0.2. 
#> 
#> Alpha if dropped
#> ----------------
#> * Coefficient alpha for all 16 items is 0.87. 
#> * Dropping any single item would not raise alpha, so every item adds to the
#>   consistency of the total score.
```

## Reliability

``` r

rel <- ctt_reliability(x)
rel
#> Reliability of the total score: 16 items, 1209 complete cases
#> 
#>               coefficient estimate lower upper
#>         Coefficient alpha    0.870 0.859 0.881
#>          Guttman lambda 2    0.873    NA    NA
#>          Guttman lambda 6    0.883    NA    NA
#>  Omega total (one factor)    0.874    NA    NA
#> 
#> Total score: Mean 80.62, SD 13.19, SEM 4.75 (based on alpha)
interpret(rel)
#> Internal consistency
#> --------------------
#> * Coefficient alpha is 0.87 (95% CI 0.86 to 0.88), which is good by common
#>   rules of thumb (.70 for research, .80 or more for decisions about
#>   individuals). 
#> * Omega total, which allows items to differ in how strongly they reflect the
#>   trait, is 0.87. 
#> 
#> Standard error of measurement
#> -----------------------------
#> * The total score has a standard deviation of 13.19, so the standard error of
#>   measurement is 4.75 points: SD x sqrt(1 - alpha). 
#> * A person's observed score is likely (about 95%) to lie within 9.3 points of
#>   their true score.
```

The standard error of measurement turns reliability into score points. A
person with a total of 80 most likely has a true score in this band:

``` r

score_band(rel, 80)
#> # A tibble: 1 × 3
#>   score lower upper
#>   <dbl> <dbl> <dbl>
#> 1    80  70.7  89.3
```

## Split-half reliability and the Spearman-Brown formula

Split the test into two halves, correlate the half scores, and step the
correlation up to the full length:

``` r

split_half(x)                              # odd versus even items
#> Split-half reliability (odd-even split, 16 items, 1209 complete cases)
#> Half 1: nfc01, nfc03, nfc05, nfc07, nfc09, nfc11, nfc13, nfc15 
#> Half 2: nfc02, nfc04, nfc06, nfc08, nfc10, nfc12, nfc14, nfc16 
#> Correlation between halves: 0.807
#> Corrected with Spearman-Brown: 0.893
split_half(x, "random", seed = 2022)
#> Split-half reliability (random split, 16 items, 1209 complete cases)
#> Half 1: nfc03, nfc04, nfc06, nfc07, nfc09, nfc11, nfc14, nfc16 
#> Half 2: nfc01, nfc02, nfc05, nfc08, nfc10, nfc12, nfc13, nfc15 
#> Correlation between halves: 0.826
#> Corrected with Spearman-Brown: 0.905
```

Every split gives a slightly different answer. Looking at all of them
shows why coefficient alpha, which is close to their mean, is the usual
choice:

``` r

gg_splits(split_half(x, "all", seed = 1))
```

![](ctt_files/figure-html/unnamed-chunk-13-1.png)

The Spearman-Brown formula predicts what happens to reliability when the
test gets shorter or longer. With only 8 items, and to reach .90:

``` r

spearman_brown(0.87, k = 0.5, items = 16)
#> # A tibble: 1 × 3
#>       k reliability items
#>   <dbl>       <dbl> <dbl>
#> 1   0.5       0.770     8
spearman_brown(0.87, target = 0.90, items = 16)
#> # A tibble: 1 × 3
#>       k reliability items
#>   <dbl>       <dbl> <dbl>
#> 1  1.34         0.9    22
gg_prophecy(0.87, items = 16, target = 0.90)
```

![](ctt_files/figure-html/unnamed-chunk-14-1.png)

## Criterion-related validity

Does the NFC score relate to the criteria the theory predicts? With the
criteria’s reliabilities (Grass et al., 2019), the correlations can also
be corrected for attenuation:

``` r

v <- ctt_validity(x, rel_criteria = c(0.791, 0.817, 0.783))
v
#> Criterion-related validity of the sum score (scale reliability 0.870)
#> 
#>           criterion    n     r lower upper p.value corrected
#>  action_orientation 1209 0.279 0.226 0.330  < .001     0.336
#>   effortful_control 1209 0.286 0.233 0.337  < .001     0.339
#>        self_control 1209 0.260 0.206 0.312  < .001     0.315
gg_validity(v, "action_orientation")
```

![](ctt_files/figure-html/unnamed-chunk-15-1.png)

The item validity index shows which items carry the link to a criterion:

``` r

gg_validity(v, "action_orientation", type = "ivi")
```

![](ctt_files/figure-html/unnamed-chunk-16-1.png)

## Fairness: DIF with Mantel-Haenszel and logistic regression

Do women and men with the same total score answer each item the same
way? For rating scales, logistic regression compares an ordinal model
with and without the group:

``` r

d <- ctt_dif(x, group = "sex", method = "logistic")
interpret(d)
#> DIF overview
#> ------------
#> * Each item was checked with logistic regression, comparing Female
#>   (reference, n = 709) with Male (focal, n = 497) at the same total score. 
#> * Matching on the total score separates DIF from impact: Groups may differ in
#>   overall ability, but people with the same score should answer an item the
#>   same way. 
#> 
#> DIF items
#> ---------
#> * 6 of 16 items show DIF: nfc01 (R-squared change 0.011, Zumbo-Thomas class
#>   A, Jodoin-Gierl class A); nfc02 (R-squared change 0.011, Zumbo-Thomas class
#>   A, Jodoin-Gierl class A); nfc09 (R-squared change 0.008, Zumbo-Thomas class
#>   A, Jodoin-Gierl class A); nfc12 (R-squared change 0.024, Zumbo-Thomas class
#>   A, Jodoin-Gierl class A); nfc14 (R-squared change 0.008, Zumbo-Thomas class
#>   A, Jodoin-Gierl class A); nfc16 (R-squared change 0.005, Zumbo-Thomas class
#>   A, Jodoin-Gierl class A). 
#> * Statistical DIF is not proof of bias: Ask content experts why the item
#>   might work differently before revising or removing it. 
#> * All flagged items are in class A: The differences are statistically
#>   significant but small. With large groups, even tiny differences reach
#>   significance, so judge DIF by its size as well as its p-value.
gg_dif(d)
```

![](ctt_files/figure-html/unnamed-chunk-17-1.png)

For 0/1 items, `method = "MH"` runs the Mantel-Haenszel test with the
ETS A, B and C classes.

## Next: IRT

When the CTT checks look good, the same data are ready for an IRT model.
Start with `select_model(x$items)`, or open the workbench with
`launch_workbench(x$items)`. `ctt_report(x)` saves the whole classical
analysis as one HTML page.

## References

Grass, J., Krieger, F., Paulus, P., Greiff, S., Strobel, A., & Strobel,
A. (2019). Thinking in action: Need for Cognition predicts self-control
together with action orientation. *PLOS ONE, 14*(8), e0220282.
<https://doi.org/10.1371/journal.pone.0220282>. Data:
<https://osf.io/wn8xm/>.
