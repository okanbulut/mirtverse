# Study 1: Parameter recovery and prediction of unseen model x scaffold pairs.
if (file.exists("../DESCRIPTION")) suppressMessages(devtools::load_all("..", quiet = TRUE)) else library(mirtverse)
reps <- as.integer(Sys.getenv("SIM_REPS", "10"))
cores <- as.integer(Sys.getenv("SIM_CORES", "2"))
conds <- expand.grid(n_tasks = c(200, 500), observed = c(0.3, 0.6), sd_scaffold = c(0.3, 0.8), sd_agent = c(0.3, 1))
one <- function(k, r) {
  cd <- conds[k, ]
  sim <- sim_agents(n_models = 15, n_scaffolds = 6, n_tasks = cd$n_tasks, sd_model = 1,
                    sd_scaffold = cd$sd_scaffold, sd_agent = cd$sd_agent, sd_task = 1.5,
                    observed = cd$observed, seed = 1000 * k + r)
  t0 <- Sys.time()
  fit <- measure_agents(sim$results, features = c("repo", "size"))
  secs <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  tr <- sim$truth
  m <- match(fit$models$model, tr$models$model); s <- match(fit$scaffolds$scaffold, tr$scaffolds$scaffold)
  pr <- predict(fit)
  tp <- tr$pairs[match(paste(pr$model, pr$scaffold), paste(tr$pairs$model, tr$pairs$scaffold)), ]
  new <- !pr$run
  v <- setNames(fit$variance$variance, fit$variance$group)
  tb <- tr$tasks$difficulty[match(fit$tasks$task, tr$tasks$task)]
  data.frame(k = k, r = r, cd, n_agents = nrow(fit$agents), seconds = secs,
             var_model = v[["model"]], var_scaffold = v[["scaffold"]], var_agent = v[["agent"]],
             cor_model = cor(fit$models$effect, tr$models$ability[m]),
             cor_scaffold = cor(fit$scaffolds$effect, tr$scaffolds$gain[s]),
             cor_ability = cor(fit$agents$ability, tr$pairs$ability[match(fit$agents$agent, tr$pairs$agent)]),
             cor_task = cor(fit$tasks$difficulty, tb),
             size_effect = fit$effects$difficulty[fit$effects$term == "size"],
             cor_unseen = cor(pr$ability[new], tp$ability[new]),
             mae_unseen = mean(abs(pr$resolve_rate[new] - tp$resolve_rate[new])),
             cover_unseen = mean(abs(pr$ability[new] - tp$ability[new]) <= 1.96 * pr$se[new]),
             n_unseen = sum(new))
}
jobs <- expand.grid(k = seq_len(nrow(conds)), r = seq_len(reps))
res <- parallel::mclapply(seq_len(nrow(jobs)), function(i) tryCatch(one(jobs$k[i], jobs$r[i]),
                          error = function(e) NULL), mc.cores = cores)
res <- do.call(rbind, res)
saveRDS(res, "results/sim.rds")
agg <- aggregate(cbind(var_model, var_scaffold, var_agent, cor_model, cor_scaffold, cor_ability,
                       cor_task, size_effect, cor_unseen, mae_unseen, cover_unseen, seconds) ~
                   n_tasks + observed + sd_scaffold + sd_agent, data = res, FUN = mean)
print(nrow(res)); print(agg, digits = 3)
