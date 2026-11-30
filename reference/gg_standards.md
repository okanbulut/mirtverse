# Plot standard-setting rounds or the Beuk compromise

`type = "rounds"`: One panel per cut, with each panelist's cut in each
round (grey points) and the panel's cut with a band of plus or minus two
standard errors of judgment. Rounds that move toward agreement show the
points closing in.

## Usage

``` r
gg_standards(p, scale = c("theta", "raw"), type = c("rounds", "beuk"))
```

## Arguments

- p:

  a pipeline after
  [`set_standards()`](https://www.okanbulut.com/mirtverse/reference/set_standards.md).

- scale:

  `"theta"` (ability) or `"raw"` (summed score), for `type = "rounds"`.

- type:

  `"rounds"` or `"beuk"`.

## Value

A ggplot object.

## Details

`type = "beuk"` (latest round with expected pass rates): The pass rate
at every summed score (black curve), each panelist's cut and expected
pass rate (grey points), the Beuk line through the panel's means (blue),
and the compromise where they meet (red).

## Examples

``` r
# \donttest{
p <- add_responses(mv_pipeline(), certexam, items = 3:34, key = certexam_key)
p <- calibrate(drop_items(p, "Q14"), model = "2PL")
bm <- data.frame(panelist = 1:6, page = c(14, 16, 15, 18, 13, 16))
p <- set_standards(p, bm, method = "bookmark")
#> Warning: Cut scores is running with 1 review open flag(s) from earlier stages:
#>   #2 [review] local_dependence: Q21 & Q22 (Q3 = 0.27)
#> Flags only warn because strict = FALSE. See flags(p).
gg_standards(p)

# }
```
