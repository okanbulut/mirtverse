# Supplementary material: Model or Scaffold?

This folder reproduces every number, table and figure in "Model or Scaffold? Decomposing the Ability of
AI Coding Agents with Explanatory Item Response Theory".

## Contents

- `R/`: Analysis scripts, run in order from `01-data.R` to `10-boot-core.R` (`00-clean.R` is sourced by
  `01-data.R`, and `07-figures.R` writes the figures).
- `data/terminalbench/responses_per_attempt.jsonl`: Per-attempt Terminal-Bench 2.0 results collected by
  Ge et al. (2026), copied from https://github.com/dariakryvosheieva/agent-psychometrics (commit
  1c34d34a0ee82c92b1c63deb834495c5440bd362) under the MIT license in `data/terminalbench/LICENSE`.
- `figures/`: The figures as produced by `R/07-figures.R`.

## Software

R 4.5.3 with eirm 0.5, lme4 2.0.6, mirt 1.47, ggplot2 4.0.4, jsonlite 2.0.0, yaml 2.3.12 and scales 1.4.0.
Install mirtverse from GitHub:

```r
install.packages(c("eirm", "lme4", "mirt", "ggplot2", "jsonlite", "yaml", "scales", "remotes"))
remotes::install_github("okanbulut/mirtverse")
```

## Steps

1. Download the SWE-bench Verified results. They are not included because the SWE-bench experiments
   repository has no license. The paper uses commit 40f164d5b8f1d249bf95a6df8b74b577fd8e519d:

   ```sh
   git clone --filter=blob:none --sparse https://github.com/SWE-bench/experiments swe
   cd swe
   git checkout 40f164d5b8f1d249bf95a6df8b74b577fd8e519d
   git sparse-checkout set evaluation/verified
   ```

2. Point the scripts at the data:

   ```sh
   export SWE_EXPERIMENTS=/path/to/swe
   export TB_DATA=$PWD/data/terminalbench/responses_per_attempt.jsonl
   ```

3. Run the scripts from this folder in order, for example
   `Rscript R/01-data.R`. `03-holdout.R` and `05-sim.R` take the longest (about 10 to 30 minutes each).
   `05-sim.R` reads `SIM_CORES` (default 2) for parallel fits.

`01-data.R` checks each run's task-level resolve rate against the score in its metadata and drops runs
that differ by more than one percentage point. Two runs are dropped, leaving the 166 runs in the paper.
