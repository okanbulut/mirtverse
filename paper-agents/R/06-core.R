# Study 2d: In the connected core (model and scaffold crossed), which terms
# are needed? Likelihood ratio tests for each crossed effect, plus the raw
# resolve-rate matrix for the figure. Then a sensitivity fit of M1 on
# disclosed, single-model runs only.
if (file.exists("../DESCRIPTION")) suppressMessages(devtools::load_all("..", quiet = TRUE)) else library(mirtverse)
d <- readRDS("cache/swe.rds")
ctrl <- lme4::glmerControl(optimizer = "nloptwrap", calc.derivs = FALSE)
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
fit <- function(f) suppressMessages(lme4::glmer(as.formula(f), data = long, family = binomial, control = ctrl))
full <- fit("y ~ 1 + (1|model) + (1|scaffold) + (1|agent) + (1|task)")
no_s <- fit("y ~ 1 + (1|model) + (1|agent) + (1|task)")
no_m <- fit("y ~ 1 + (1|scaffold) + (1|agent) + (1|task)")
no_a <- fit("y ~ 1 + (1|model) + (1|scaffold) + (1|task)")
lr <- function(small) { t <- anova(small, full); data.frame(chisq = t$Chisq[2], df = t$Df[2], p = t$`Pr(>Chisq)`[2]) }
tests <- rbind(cbind(drop = "scaffold", lr(no_s)), cbind(drop = "model", lr(no_m)), cbind(drop = "pair", lr(no_a)))
vc <- function(m) { v <- as.data.frame(lme4::VarCorr(m)); setNames(v$vcov, v$grp) }
rates <- aggregate(resolved ~ model + scaffold + agent, core, mean)
res <- list(tests = tests, var_full = vc(full), var_no_pair = vc(no_a), var_no_scaffold = vc(no_s), rates = rates,
            runs = nrow(a), models = length(unique(a$model)), scaffolds = length(unique(a$scaffold)))
print(res[c("tests", "var_full", "var_no_pair", "var_no_scaffold")])
saveRDS(res, "results/core.rds")

# sensitivity: drop undisclosed and ensemble runs
s <- d[!d$ensemble & !grepl("^undisclosed:", d$model), ]
t0 <- Sys.time(); fs <- measure_agents(s)
res$sens <- list(runs = length(unique(s$agent)), models = length(unique(s$model)),
                 scaffolds = length(unique(s$scaffold)), variance = fs$variance,
                 minutes = as.numeric(difftime(Sys.time(), t0, units = "mins")))
print(res$sens)
saveRDS(res, "results/core.rds")
