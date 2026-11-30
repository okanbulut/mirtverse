# Robustness checks for Study 3 (Terminal-Bench 2.0) and the SWE-bench core.
suppressMessages({library(lme4)})
path <- Sys.getenv("TB_DATA", "/tmp/tb/agent-psychometrics/data/terminalbench/responses_per_attempt.jsonl")
norm <- function(x) { x <- tolower(trimws(x)); x <- gsub("[ ._]+", "-", x)
  sub("^claude-(\\d+-\\d+)-(opus|sonnet|haiku)$", "claude-\\2-\\1", x) }
rows <- list(); runs <- list(); k <- 0
for (l in readLines(path)) {
  d <- jsonlite::fromJSON(l, simplifyVector = FALSE); k <- k + 1; m <- d$metadata
  id <- sprintf("%s#%d", d$subject_id, k)
  model <- norm(m$model); ens <- model == "multiple"; if (ens) model <- paste0("multiple:", id)
  runs[[k]] <- data.frame(run = id, model = model, scaffold = norm(m$agent), model_raw = m$model,
                          scaffold_raw = m$agent, ensemble = ens)
  r <- d$responses
  rows[[k]] <- data.frame(run = id, task = names(r), s = vapply(r, `[[`, 0, "successes"), n = vapply(r, `[[`, 0, "trials"))
}
runs <- do.call(rbind, runs); dat <- merge(do.call(rbind, rows), runs, by = "run"); dat <- dat[dat$n > 0, ]
cat("model names merged by cleaning:\n"); tab <- unique(runs[, c("model_raw", "model")])
print(tab[tab$model %in% tab$model[duplicated(tab$model)], ])
fitb <- function(data, opt = "nloptwrap", f = "(1|model) + (1|scaffold) + (1|run) + (1|task)")
  suppressMessages(glmer(as.formula(paste("cbind(s, n - s) ~ 1 +", f)), data = data, family = binomial,
                         control = glmerControl(optimizer = opt, calc.derivs = FALSE)))
share <- function(m) { v <- as.data.frame(VarCorr(m)); v <- setNames(v$vcov, v$grp)
  g <- intersect(c("model", "scaffold", "run"), names(v)); round(v[g] / sum(v[g]), 3) }
chk <- list()
chk$main <- share(fitb(dat))
chk$bobyqa <- share(fitb(dat, "bobyqa"))
raw <- dat; raw$model <- ifelse(raw$ensemble, raw$model, raw$model_raw); raw$scaffold <- raw$scaffold_raw
chk$raw_names <- share(fitb(raw))
chk$no_ensembles <- share(fitb(dat[!dat$ensemble, ]))
five <- tapply(dat$n == 5, dat$run, mean); chk$five_trials_runs <- sum(five >= 0.9)
chk$mostly_five <- share(fitb(dat[dat$run %in% names(five)[five >= 0.9], ]))
bin <- dat; bin$s <- as.integer(bin$s / bin$n >= 0.5); bin$n <- 1
chk$majority_binary <- share(fitb(bin))
print(chk)
# parametric bootstrap of the shares (all runs)
m1 <- fitb(dat); set.seed(2026)
B <- as.integer(Sys.getenv("BOOT", "100"))
sims <- simulate(m1, nsim = B)
bs <- t(vapply(seq_len(B), function(b) { x <- dat; x$s <- sims[[b]][, 1]
  out <- tryCatch(share(fitb(x)), error = function(e) rep(NA, 3)); setNames(as.numeric(out), c("model", "scaffold", "run")) }, numeric(3)))
chk$boot <- apply(bs, 2, quantile, c(.025, .975), na.rm = TRUE)
print(chk$boot)
saveRDS(chk, "results/checks_tb.rds")
