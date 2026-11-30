# Read SWE-bench Verified runs from a local clone of
# https://github.com/SWE-bench/experiments (evaluation/verified) and clean
# model and scaffold names. The raw results are not redistributed here.
if (file.exists("../DESCRIPTION")) suppressMessages(devtools::load_all("..", quiet = TRUE)) else library(mirtverse)
source("R/00-clean.R")
for (f in c("cache", "results", "figures")) dir.create(f, showWarnings = FALSE)
swe_path <- Sys.getenv("SWE_EXPERIMENTS", "/tmp/swe")
d <- read_swebench(swe_path)
d <- clean_runs(d)
# Quality check: Compare each run's per-task results with the resolve rate in
# its metadata.yaml (info: resolved). Two runs disagree by more than one point
# because their per_instance_details.json files are broken (every task or
# most tasks marked unresolved), so they are dropped.
reported <- vapply(unique(d$agent), function(a) {
  m <- yaml::read_yaml(file.path(swe_path, "evaluation", "verified", a, "metadata.yaml"))
  r <- suppressWarnings(as.numeric(m$info$resolved)); if (length(r) == 1) r else NA_real_
}, 0)
ours <- 100 * tapply(d$resolved, d$agent, mean)[names(reported)]
broken <- names(reported)[!is.na(reported) & abs(ours - reported) > 1]
print(data.frame(run = broken, reported = reported[broken], per_task = ours[broken]))
qc <- list(checked = sum(!is.na(reported)), broken = broken)
d <- d[!d$agent %in% broken, ]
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
  top_scaffolds = head(sort(table(a$scaffold), decreasing = TRUE), 6), qc = qc)
saveRDS(desc, "results/descriptives.rds")
str(desc)
