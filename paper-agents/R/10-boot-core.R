# Parametric bootstrap intervals for the variance shares in the SWE-bench
# connected core, plus a check with a second optimizer.
suppressMessages({library(lme4)})
d <- readRDS("cache/swe.rds")
a <- d[!duplicated(d$agent), ]
repeat {
  nm <- tapply(a$scaffold, a$model, function(z) length(unique(z)))
  ns <- tapply(a$model, a$scaffold, function(z) length(unique(z)))
  keep <- nm[a$model] > 1 & ns[a$scaffold] > 1
  if (all(keep)) break
  a <- a[keep, ]
}
core <- d[d$agent %in% a$agent, ]
long <- data.frame(y = core$resolved, task = factor(core$task), model = factor(core$model),
                   scaffold = factor(core$scaffold), agent = factor(core$agent))
f <- y ~ 1 + (1|model) + (1|scaffold) + (1|agent) + (1|task)
fitc <- function(x, opt = "nloptwrap") suppressMessages(glmer(f, data = x, family = binomial,
  control = glmerControl(optimizer = opt, calc.derivs = FALSE)))
share <- function(m) { v <- as.data.frame(VarCorr(m)); v <- setNames(v$vcov, v$grp)
  v[c("model", "scaffold", "agent")] / sum(v[c("model", "scaffold", "agent")]) }
m <- fitc(long); out <- list(main = share(m), bobyqa = share(fitc(long, "bobyqa")))
set.seed(2026); B <- as.integer(Sys.getenv("BOOT", "100")); sims <- simulate(m, nsim = B)
bs <- t(vapply(seq_len(B), function(b) { x <- long; x$y <- sims[[b]]
  tryCatch(share(fitc(x)), error = function(e) rep(NA_real_, 3)) }, numeric(3)))
out$boot <- apply(bs, 2, quantile, c(.025, .975), na.rm = TRUE)
print(out); saveRDS(out, "results/boot_core.rds")
