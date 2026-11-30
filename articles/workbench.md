# The mirtverse workbench

The workbench is a point-and-click app for people who would rather not
write R code. It runs the same functions you would call yourself, and it
writes the R code for everything you do, so you can rerun the analysis
later or learn R along the way.

``` r

library(mirtverse)
launch_workbench()

# or start with your own data already loaded
launch_workbench(my_data)
```

To see it in action first, watch the [90-second workbench
tour](https://youtu.be/huSxZzaFNs0) (with captions).

## The tabs

The first seven tabs take one dataset from a file to a report. The last
four are for testing programs and AI work, and you can skip them for an
ordinary analysis.

| Tab | What you do |
|----|----|
| 1\. Data | Pick an example dataset or upload CSV, Excel, SPSS, Stata or RDS. Choose the item columns, enter an answer key to score multiple-choice items, and declare missing-value codes. |
| 2\. Explore | Classical item statistics, Cronbach’s alpha and the total-score distribution. |
| 3\. Model | Let mirtverse compare models and recommend one, or choose the item type and number of dimensions yourself. |
| 4\. Results | Plain-language interpretation, item table with flags, parameters, all graphics, and item health cards. |
| 5\. Scores | Person scores (EAP, MAP, ML or WLE) with standard errors, a CSV download, and the sum-score conversion table. |
| 6\. Response times | Upload response times to fit the joint model and flag rapid guessing with the residual rule or the NT10, NT15 or NT20 normative thresholds. |
| 7\. Report & code | Download the HTML report and the R script that reproduces the analysis. |
| 8\. Pipeline | Run the data through the [assessment pipeline](https://www.okanbulut.com/mirtverse/articles/assessment-pipeline.html)’s intake and calibration checks, or load a pipeline saved from R. See the stage tracker, select flags to acknowledge, override or drop items, recalibrate, and download the pipeline and its report. |
| 9\. Knowledge graph | Describe what the test measures as a graph of concepts, prerequisites and items (the fraction subtraction data, the simulated fractions test or your own Q-matrix), check it, and fit the confirmatory model it implies to the data from the Data tab. |
| 10\. Agents | Start a crew of language-model agents from a short brief. They draft the blueprint, write and check items and prepare human review, and stop at checkpoints where you approve, reject items or stop. See [Agent crews](https://www.okanbulut.com/mirtverse/articles/agent-crew.html). |
| 11\. Standard setting | Turn a panel’s ratings into cut scores by the Angoff, modified Angoff, Yes/No or Bookmark method, one round at a time, on the calibrated pipeline from the Pipeline tab. Download a blank rating sheet, upload each round’s ratings, see the panel’s cut, its SEJ and the items to discuss, and check an Angoff cut against the Beuk compromise. |

## Sharing the app

The workbench is an ordinary Shiny app. To host it for colleagues or
students, put this in an `app.R` file and deploy it to shinyapps.io or
Posit Connect:

``` r

library(mirtverse)
workbench_app()
```

The workbench is a tool for doing an analysis. To show finished results
to people who do not use R, build a dashboard instead: See [Sharing
results with a
dashboard](https://www.okanbulut.com/mirtverse/articles/dashboards.md).
