# Study 3: Terminal-Bench 2.0. Task-level results with repeated attempts,
# from the MIT-licensed repository of Ge et al. (2026):
# https://github.com/dariakryvosheieva/agent-psychometrics
# (data/terminalbench/responses_per_attempt.jsonl). Set TB_DATA to that file.
suppressMessages({library(lme4)})
path <- Sys.getenv("TB_DATA", "/tmp/tb/agent-psychometrics/data/terminalbench/responses_per_attempt.jsonl")
ctrl <- glmerControl(optimizer = "nloptwrap", calc.derivs = FALSE)
norm <- function(x) {
  x <- tolower(trimws(x)); x <- gsub("[ ._]+", "-", x)
  x <- sub("^claude-(\\d+-\\d+)-(opus|sonnet|haiku)$", "claude-\\2-\\1", x)
  x
}
rows <- list(); runs <- list(); k <- 0
for (l in readLines(path)) {
  d <- jsonlite::fromJSON(l, simplifyVector = FALSE); k <- k + 1
  m <- d$metadata; id <- sprintf("%s#%d", d$subject_id, k)
  model <- norm(m$model); scaffold <- norm(m$agent)
  ens <- model == "multiple"; if (ens) model <- paste0("multiple:", id)
  runs[[k]] <- data.frame(run = id, model = model, scaffold = scaffold, ensemble = ens, date = m$date)
  r <- d$responses
  rows[[k]] <- data.frame(run = id, task = names(r), s = vapply(r, `[[`, 0, "successes"),
                          n = vapply(r, `[[`, 0, "trials"))
}
runs <- do.call(rbind, runs); dat <- do.call(rbind, rows)
dat <- merge(dat, runs[, c("run", "model", "scaffold")], by = "run")
dat <- dat[dat$n > 0, ]
for (v in c("run", "task", "model", "scaffold")) dat[[v]] <- factor(dat[[v]])
nm <- tapply(runs$scaffold, runs$model, function(z) length(unique(z)))
ns <- tapply(runs$model, runs$scaffold, function(z) length(unique(z)))
desc <- list(runs = nrow(runs), tasks = nlevels(dat$task), attempts = sum(dat$n), successes = sum(dat$s),
             models = length(unique(runs$model)), models_disclosed = sum(!runs$ensemble),
             ensemble_runs = sum(runs$ensemble), scaffolds = length(unique(runs$scaffold)),
             models_multi_scaffold = sum(nm > 1), scaffolds_multi_model = sum(ns > 1),
             terminus_runs = sum(runs$scaffold == "terminus-2"), rate = sum(dat$s) / sum(dat$n),
             run_rate = range(tapply(dat$s, dat$run, sum) / tapply(dat$n, dat$run, sum)),
             trials = table(dat$n), date = range(runs$date))
print(desc)

fit <- function(f, data = dat) suppressMessages(glmer(as.formula(paste("cbind(s, n - s) ~ 1 +", f)), data = data,
                                                     family = binomial, control = ctrl))
vc <- function(m) { v <- as.data.frame(VarCorr(m)); setNames(v$vcov, v$grp) }
t0 <- Sys.time()
m0 <- fit("(1|run) + (1|task)")
m1 <- fit("(1|model) + (1|scaffold) + (1|run) + (1|task)")
ma <- fit("(1|model) + (1|scaffold) + (1|task)")
mins <- as.numeric(difftime(Sys.time(), t0, units = "mins"))
v1 <- vc(m1); share <- v1[c("model", "scaffold", "run")] / sum(v1[c("model", "scaffold", "run")])
res <- list(desc = desc, minutes = mins, aic = c(m0 = AIC(m0), m1 = AIC(m1), add = AIC(ma)),
            bic = c(m0 = BIC(m0), m1 = BIC(m1), add = BIC(ma)),
            lrt_m0_m1 = anova(m0, m1), lrt_add_m1 = anova(ma, m1), var_m1 = v1, share_m1 = share, var_add = vc(ma))
print(res[-1])

# connected core
a <- runs
repeat {
  nm <- tapply(a$scaffold, a$model, function(z) length(unique(z)))
  ns <- tapply(a$model, a$scaffold, function(z) length(unique(z)))
  keep <- nm[a$model] > 1 & ns[a$scaffold] > 1
  if (all(keep)) break
  a <- a[keep, ]
}
cd <- droplevels(dat[dat$run %in% a$run, ])
c1 <- fit("(1|model) + (1|scaffold) + (1|run) + (1|task)", cd)
cs <- fit("(1|model) + (1|run) + (1|task)", cd)
cm <- fit("(1|scaffold) + (1|run) + (1|task)", cd)
ca <- fit("(1|model) + (1|scaffold) + (1|task)", cd)
lr <- function(small) { t <- anova(small, c1); data.frame(chisq = t$Chisq[2], df = t$Df[2], p = t$`Pr(>Chisq)`[2]) }
vcc <- vc(c1)
res$core <- list(runs = nrow(a), models = length(unique(a$model)), scaffolds = length(unique(a$scaffold)),
                 scaffold_list = sort(table(a$scaffold), decreasing = TRUE),
                 var = vcc, share = vcc[c("model", "scaffold", "run")] / sum(vcc[c("model", "scaffold", "run")]),
                 var_add = vc(ca),
                 tests = rbind(cbind(drop = "scaffold", lr(cs)), cbind(drop = "model", lr(cm)), cbind(drop = "pair", lr(ca))))
rates <- aggregate(cbind(s, n) ~ model + scaffold, cd, sum); rates$rate <- rates$s / rates$n
res$core$rates <- rates
print(res$core[c("runs", "models", "scaffolds", "scaffold_list", "var", "share", "var_add", "tests")])
saveRDS(res, "results/terminal.rds")

# fixed reference scaffold: model effects estimated without any Terminus 2 run
# against the abilities of the Terminus 2 runs themselves
nt <- droplevels(dat[runs$scaffold[match(dat$run, runs$run)] != "terminus-2", ])
mn <- fit("(1|model) + (1|scaffold) + (1|run) + (1|task)", nt)
me <- ranef(mn)$model; me <- setNames(me[, 1], rownames(me))
ab0 <- ranef(m0)$run; ab0 <- setNames(ab0[, 1], rownames(ab0))
tr <- runs[runs$scaffold == "terminus-2" & runs$model %in% names(me), ]
res$terminus <- list(n = nrow(tr), cor = cor(me[tr$model], ab0[tr$run]),
                     spearman = cor(me[tr$model], ab0[tr$run], method = "spearman"),
                     data = data.frame(model = tr$model, model_effect = me[tr$model], terminus_ability = ab0[tr$run]))
print(res$terminus[1:3])
saveRDS(res, "results/terminal.rds")

# leave one run out: predict each run from its model and scaffold alone
cv <- function(m, grp) { r <- ranef(m, condVar = TRUE)[[grp]]; setNames(as.numeric(attr(r, "postVar")), rownames(r)) }
eap <- function(s, n, b, mu, sd) {
  g <- seq(mu - 6 * sd, mu + 6 * sd, length.out = 241)
  ll <- vapply(g, function(t) sum(dbinom(s, n, plogis(t - b), log = TRUE)), 0) + dnorm(g, mu, sd, log = TRUE)
  w <- exp(ll - max(ll)); w <- w / sum(w); e <- sum(w * g); c(est = e, se = sqrt(sum(w * (g - e)^2)))
}
out <- list()
for (i in seq_len(nrow(runs))) {
  id <- runs$run[i]; mo <- runs$model[i]; sc <- runs$scaffold[i]
  tr_d <- droplevels(dat[dat$run != id, ]); te <- dat[dat$run == id, ]
  seen_m <- mo %in% tr_d$model; seen_s <- sc %in% tr_d$scaffold
  pair_seen <- any(tr_d$model == mo & tr_d$scaffold == sc)
  f <- tryCatch(fit("(1|model) + (1|scaffold) + (1|run) + (1|task)", tr_d), error = function(e) NULL)
  if (is.null(f)) next
  v <- vc(f); fe <- fixef(f)[[1]]
  rt <- ranef(f)$task; b <- -(fe + setNames(rt[, 1], rownames(rt)))
  rm <- ranef(f)$model; rs <- ranef(f)$scaffold
  em <- if (seen_m) rm[mo, 1] else 0; es <- if (seen_s) rs[sc, 1] else 0
  vm <- if (seen_m) cv(f, "model")[[mo]] else v[["model"]]
  vs <- if (seen_s) cv(f, "scaffold")[[sc]] else v[["scaffold"]]
  th <- em + es; se <- sqrt(vm + vs + v[["run"]])
  ab_tr <- ranef(f)$run[, 1] + rm[runs$model[match(rownames(ranef(f)$run), runs$run)], 1] +
    rs[runs$scaffold[match(rownames(ranef(f)$run), runs$run)], 1]
  ob <- eap(te$s, te$n, b[as.character(te$task)], mean(ab_tr), sd(ab_tr))
  # additive rate baseline and model mean
  rr <- tapply(tr_d$s, tr_d$run, sum) / tapply(tr_d$n, tr_d$run, sum)
  rm_ <- tapply(rr, runs$model[match(names(rr), runs$run)], mean)
  rs_ <- tapply(rr, runs$scaffold[match(names(rr), runs$run)], mean)
  g <- mean(rr); mr <- if (seen_m) rm_[[mo]] else g; sr <- if (seen_s) rs_[[sc]] else g
  out[[id]] <- data.frame(run = id, model = mo, scaffold = sc, seen_model = seen_m, seen_scaffold = seen_s,
                          pair_seen = pair_seen, observed = sum(te$s) / sum(te$n),
                          irt_rate = mean(plogis(th - b)), grand = g, model_mean = mr,
                          additive = min(1, max(0, mr + sr - g)), theta = th, se = se,
                          obs_theta = ob[["est"]], obs_se = ob[["se"]])
  if (i %% 20 == 0) message(i, " of ", nrow(runs))
}
loo <- do.call(rbind, out)
loo$group <- ifelse(loo$pair_seen, "pair seen", ifelse(loo$seen_model & loo$seen_scaffold, "both seen apart",
             ifelse(loo$seen_model | loo$seen_scaffold, "one seen", "neither seen")))
sm <- do.call(rbind, lapply(split(loo, loo$group), function(z) data.frame(
  group = z$group[1], n = nrow(z), grand = mean(abs(z$grand - z$observed)), model = mean(abs(z$model_mean - z$observed)),
  additive = mean(abs(z$additive - z$observed)), irt = mean(abs(z$irt_rate - z$observed)),
  coverage = mean(abs(z$theta - z$obs_theta) <= 1.96 * sqrt(z$se^2 + z$obs_se^2)))))
print(sm, digits = 3)
res$loo <- loo; res$loo_summary <- sm
saveRDS(res, "results/terminal.rds")
