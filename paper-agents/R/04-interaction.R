# Study 2c: Is ability additive in model and scaffold? Compare M1 with the
# purely additive model (no run-level term) and count rank reversals.
if (file.exists("../DESCRIPTION")) suppressMessages(devtools::load_all("..", quiet = TRUE)) else library(mirtverse)
d <- readRDS("cache/swe.rds"); fits <- readRDS("cache/fits.rds"); m1 <- fits$m1
long <- data.frame(y = d$resolved, task = factor(d$task), model = factor(d$model),
                   scaffold = factor(d$scaffold), agent = factor(d$agent))
ctrl <- lme4::glmerControl(optimizer = "nloptwrap", calc.derivs = FALSE)
add <- suppressMessages(eirm::eirm("y ~ 1 + (1|model) + (1|scaffold) + (1|task)", data = long, control = ctrl))$model
lrt <- anova(add, m1$fit)
# rank reversals: two models, each run in the same two scaffolds
ag <- m1$agents
key <- split(ag, ag$model)
key <- key[vapply(key, function(z) length(unique(z$scaffold)) > 1, TRUE)]
mods <- names(key); flips <- 0; total <- 0; ex <- list()
for (i in seq_along(mods)) for (j in seq_along(mods)) if (i < j) {
  a <- key[[i]]; b <- key[[j]]
  sc <- intersect(a$scaffold, b$scaffold)
  if (length(sc) < 2) next
  dif <- sapply(sc, function(s) mean(a$ability[a$scaffold == s]) - mean(b$ability[b$scaffold == s]))
  for (u in seq_along(sc)) for (v in seq_along(sc)) if (u < v) {
    total <- total + 1
    se <- 0
    if (sign(dif[u]) != sign(dif[v])) { flips <- flips + 1; ex[[length(ex) + 1]] <- data.frame(m1 = mods[i], m2 = mods[j], s1 = sc[u], s2 = sc[v], d1 = dif[u], d2 = dif[v]) }
  }
}
res <- list(lrt = lrt, var_additive = as.data.frame(lme4::VarCorr(add)), flips = flips, comparisons = total,
            examples = do.call(rbind, ex), sd_agent = sqrt(m1$variance$variance[m1$variance$group == "agent"]))
# the connected core: runs whose model was run in 2+ scaffolds and whose
# scaffold ran 2+ models, where model and scaffold are separately identified
a <- d[!duplicated(d$agent), ]
repeat {
  nm <- tapply(a$scaffold, a$model, function(z) length(unique(z)))
  ns <- tapply(a$model, a$scaffold, function(z) length(unique(z)))
  keep <- nm[a$model] > 1 & ns[a$scaffold] > 1
  if (all(keep)) break
  a <- a[keep, ]
}
core <- d[d$agent %in% a$agent, ]
fc <- measure_agents(core)
res$core <- list(runs = nrow(a), models = length(unique(a$model)), scaffolds = length(unique(a$scaffold)),
                 variance = fc$variance, scaffolds_tab = fc$scaffolds, models_tab = fc$models)
saveRDS(res, "results/interaction.rds")
print(res)
