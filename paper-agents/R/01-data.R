# Read SWE-bench Verified runs from a local clone of
# https://github.com/SWE-bench/experiments (evaluation/verified) and clean
# model and scaffold names. The raw results are not redistributed here.
suppressMessages(devtools::load_all("..", quiet = TRUE))
source("R/00-clean.R")
swe_path <- Sys.getenv("SWE_EXPERIMENTS", "/tmp/swe")
d <- read_swebench(swe_path)
d <- clean_runs(d)
saveRDS(d, "cache/swe.rds")
a <- d[!duplicated(d$agent), ]
ms <- tapply(a$scaffold, a$model, function(z) length(unique(z)))
desc <- list(
  runs = nrow(a), tasks = length(unique(d$task)), results = nrow(d),
  models = length(unique(a$model)), models_disclosed = sum(!grepl("^undisclosed", unique(a$model))),
  undisclosed_runs = sum(grepl("^undisclosed", a$model)), ensemble_runs = sum(a$ensemble),
  scaffolds = length(unique(a$scaffold)), models_multi_scaffold = sum(ms > 1),
  runs_multi_model = sum(a$model %in% names(ms)[ms > 1]),
  repos = length(unique(d$repo)), resolve_rate = mean(d$resolved),
  agent_rate_range = range(tapply(d$resolved, d$agent, mean)),
  task_all0 = sum(tapply(d$resolved, d$task, max) == 0),
  task_all1 = sum(tapply(d$resolved, d$task, min) == 1),
  top_scaffolds = head(sort(table(a$scaffold), decreasing = TRUE), 6))
saveRDS(desc, "results/descriptives.rds")
str(desc)
