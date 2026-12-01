# Model or Scaffold? (preprint)

Code and LaTeX source for the preprint "Model or Scaffold? Decomposing the Ability of AI Coding Agents
with Explanatory Item Response Theory", available at https://arxiv.org/abs/2611.41619
(arXiv:2611.41619).

1. Get the SWE-bench results (not redistributed here):
   `git clone --depth 1 --filter=blob:none --sparse https://github.com/SWE-bench/experiments`,
   then `git sparse-checkout set evaluation/verified`, and set `SWE_EXPERIMENTS` to the clone.
2. For Study 3, clone https://github.com/dariakryvosheieva/agent-psychometrics (MIT) and set `TB_DATA` to
   `data/terminalbench/responses_per_attempt.jsonl` in that clone; `R/08-terminal.R` reads it.
3. From this folder, run the scripts in `R/` in order (`00-clean.R` is sourced by `01-data.R`).
   `03-holdout.R` and `05-sim.R` take the longest (about 10 to 30 minutes each).
4. `R/07-figures.R` writes `figures/`, then build the PDF:
   `pdflatex paper && biber paper && pdflatex paper && pdflatex paper`.
