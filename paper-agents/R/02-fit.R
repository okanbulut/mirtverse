# Study 2a: Fit Rasch (M0), model + scaffold (M1) and + repository (M2).
if (file.exists("../DESCRIPTION")) suppressMessages(devtools::load_all("..", quiet = TRUE)) else library(mirtverse)
d <- readRDS("cache/swe.rds")
tm <- function(expr) { t0 <- Sys.time(); v <- expr; attr(v, "minutes") <- as.numeric(difftime(Sys.time(), t0, units = "mins")); v }
m0 <- tm(measure_agents(d, model = NULL, scaffold = NULL))
m1 <- tm(measure_agents(d))
m2 <- tm(measure_agents(d, features = "repo"))
saveRDS(list(m0 = m0, m1 = m1, m2 = m2), "cache/fits.rds")
cmp <- data.frame(model = c("M0 Rasch", "M1 + model + scaffold", "M2 + repository"),
                  AIC = sapply(list(m0, m1, m2), function(f) AIC(f$fit)),
                  BIC = sapply(list(m0, m1, m2), function(f) BIC(f$fit)),
                  logLik = sapply(list(m0, m1, m2), function(f) as.numeric(logLik(f$fit))),
                  reliability = sapply(list(m0, m1, m2), `[[`, "reliability"),
                  minutes = sapply(list(m0, m1, m2), attr, "minutes"))
lrt <- anova(m0$fit, m1$fit, m2$fit)
saveRDS(list(compare = cmp, lrt = lrt, variance = m1$variance, variance2 = m2$variance,
             effects = m2$effects, features_r2 = m2$features_r2,
             models = m1$models, scaffolds = m1$scaffolds, agents = m1$agents,
             tasks = m1$tasks), "results/fits.rds")
print(cmp); print(lrt); print(m1$variance); print(m2$variance); print(m2$features_r2)
# Rasch vs 2PL with mirt on the agent x task matrix (tasks with variance only)
X <- tapply(d$resolved, list(d$agent, d$task), mean)
X <- X[, apply(X, 2, function(z) length(unique(z[!is.na(z)])) > 1)]
r <- mirt::mirt(as.data.frame(X), 1, "Rasch", verbose = FALSE)
t2 <- mirt::mirt(as.data.frame(X), 1, "2PL", verbose = FALSE, technical = list(NCYCLES = 2000))
a2 <- mirt::anova(r, t2)
th0 <- mirt::fscores(r)[, 1]; th2 <- mirt::fscores(t2)[, 1]
cmp_2pl <- list(anova = a2, cor_theta = cor(th0, th2), n_tasks = ncol(X),
                cor_m1 = cor(th0, m1$agents$ability[match(rownames(X), m1$agents$agent)]),
                a_quantiles = quantile(mirt::coef(t2, simplify = TRUE, IRTpars = TRUE)$items[, "a"], c(.1, .5, .9)))
saveRDS(cmp_2pl, "results/rasch_2pl.rds")
print(cmp_2pl)
