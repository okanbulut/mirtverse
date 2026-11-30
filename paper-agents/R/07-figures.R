# Figures for the paper. Reads results/*.rds, writes figures/*.pdf.
suppressMessages({library(ggplot2)})
pal <- c(model = "#1c5cab", scaffold = "#86b6ef", pair = "#c0302b")
theme_set(theme_minimal(base_size = 10) + theme(panel.grid.minor = element_blank(), legend.position = "bottom"))
save <- function(p, f, w = 6.5, h = 3.2) ggsave(file.path("figures", f), p, width = w, height = h, device = cairo_pdf)
fits <- readRDS("results/fits.rds"); core <- readRDS("results/core.rds")

# 1. Where ability variance sits: all runs vs the connected core
sh <- function(v, lab) { v <- v[c("model", "scaffold", "agent")]; v[is.na(v)] <- 0
  data.frame(sample = lab, part = c("model", "scaffold", "pair"), share = v / sum(v), var = v) }
v1 <- setNames(fits$variance$variance, fits$variance$group)
d1 <- rbind(sh(v1, sprintf("All %d runs", nrow(fits$agents))),
            sh(core$var_full, sprintf("Connected core (%d runs)", core$runs)),
            sh(c(core$var_no_pair, agent = 0), "Core, additive model\n(no pair term)"))
if (!is.null(core$sens)) {
  vs <- setNames(core$sens$variance$variance, core$sens$variance$group)
  d1 <- rbind(d1, sh(vs, sprintf("Disclosed single-model\nruns (%d)", core$sens$runs)))
}
d1$bench <- "SWE-bench\nVerified"
if (file.exists("results/terminal.rds")) {
  tb <- readRDS("results/terminal.rds")
  tv <- function(v) { names(v)[names(v) == "run"] <- "agent"; v }
  d2 <- rbind(sh(tv(tb$var_m1), sprintf("All %d runs ", tb$desc$runs)),
              sh(tv(tb$core$var), sprintf("Connected core (%d runs) ", tb$core$runs)))
  d2$bench <- "Terminal-\nBench 2.0"
  d1 <- rbind(d1, d2)
  dt <- tb$terminus$data
  p6 <- ggplot(dt, aes(model_effect, terminus_ability)) + geom_smooth(method = "lm", se = FALSE, colour = "grey70", linewidth = 0.5) +
    geom_point(colour = "#1c5cab", size = 2) +
    labs(x = "Model effect, estimated without Terminus 2 runs", y = "Ability in Terminus 2",
         subtitle = sprintf("%d models, r = %.2f", nrow(dt), tb$terminus$cor))
  save(p6, "fig-terminus.pdf", w = 4, h = 3.4)
}
d1$sample <- factor(d1$sample, rev(unique(d1$sample)))
d1$part <- factor(d1$part, c("model", "scaffold", "pair"))
p1 <- ggplot(d1, aes(share, sample, fill = part)) + geom_col(width = 0.6, position = position_stack(reverse = TRUE)) +
  geom_text(aes(label = ifelse(share > 0.06, sprintf("%.0f%%", 100 * share), "")), position = position_stack(vjust = 0.5, reverse = TRUE),
            size = 3, colour = ifelse(d1$part == "scaffold", "black", "white")) +
  scale_fill_manual(values = pal, labels = c("Language model", "Scaffold", "Model-scaffold pair")) +
  scale_x_continuous(labels = scales::percent, expand = c(0, 0)) +
  facet_grid(bench ~ ., scales = "free_y", space = "free_y") + theme(strip.text.y = element_text(angle = 0, hjust = 0)) +
  labs(x = "Share of ability variance", y = NULL, fill = NULL)
save(p1, "fig-variance.pdf", h = 3.6)

# 2. The connected core: resolve rate of every run
r <- core$rates
r <- aggregate(resolved ~ model + scaffold, r, mean)
om <- names(sort(tapply(r$resolved, r$model, mean))); os <- names(sort(tapply(r$resolved, r$scaffold, mean)))
r$model <- factor(r$model, om); r$scaffold <- factor(r$scaffold, os)
p2 <- ggplot(r, aes(scaffold, model, fill = resolved)) + geom_tile(colour = "white") +
  geom_text(aes(label = sprintf("%.0f", 100 * resolved)), size = 2.8) +
  scale_fill_gradient2(low = "#c0302b", mid = "#f0efec", high = "#1c5cab", midpoint = mean(r$resolved),
                       labels = scales::percent) +
  labs(x = "Scaffold", y = "Language model", fill = "Resolved") +
  theme(axis.text.x = element_text(angle = 35, hjust = 1), panel.grid = element_blank(), legend.position = "right")
save(p2, "fig-core.pdf", h = 3.6)

# 3. Held-out runs
if (file.exists("results/holdout.rds")) {
  ho <- readRDS("results/holdout.rds"); pr <- ho$pred
  pr$group <- ifelse(pr$pair_seen, "Same pair seen", ifelse(pr$seen_model & pr$seen_scaffold, "Both seen apart",
              ifelse(pr$seen_model | pr$seen_scaffold, "One seen", "Neither seen")))
  long <- rbind(
    data.frame(group = pr$group, method = "Grand mean", err = abs(pr$grand_rate - pr$observed)),
    data.frame(group = pr$group, method = "Model mean", err = abs(pr$model_rate - pr$observed)),
    data.frame(group = pr$group, method = "Additive rates", err = abs(pr$additive_rate - pr$observed)),
    data.frame(group = pr$group, method = "Explanatory IRT", err = abs(pr$irt_rate - pr$observed)))
  ag <- aggregate(err ~ group + method, long, mean)
  n <- table(pr$group); lv <- c("Same pair seen", "Both seen apart", "One seen", "Neither seen")
  ag$group <- factor(sprintf("%s (n = %d)", ag$group, n[ag$group]), sprintf("%s (n = %d)", lv, n[lv]))
  ag$method <- factor(ag$method, c("Grand mean", "Model mean", "Additive rates", "Explanatory IRT"))
  p3 <- ggplot(ag, aes(100 * err, method, colour = method == "Explanatory IRT")) + geom_point(size = 2.5) +
    facet_wrap(~group, ncol = 4) + scale_colour_manual(values = c("grey55", "#1c5cab"), guide = "none") +
    labs(x = "Mean absolute error in resolve rate (percentage points)", y = NULL)
  save(p3, "fig-holdout.pdf", w = 7, h = 2.4)

  ct <- ho$cat
  cc <- do.call(rbind, lapply(split(ct, ct$tasks), function(z) rbind(
    data.frame(tasks = z$tasks[1], method = "Adaptive", cor = cor(z$cat_theta, z$full_theta), mae = 100 * mean(abs(z$cat_rate - z$observed))),
    data.frame(tasks = z$tasks[1], method = "Random", cor = mean(sapply(paste0("rnd_t", 1:5), function(v) cor(z[[v]], z$full_theta))), mae = 100 * mean(z$rnd_abs_irt)))))
  cl <- rbind(data.frame(cc[, 1:2], what = "Correlation with full-benchmark ability", value = cc$cor),
              data.frame(cc[, 1:2], what = "Error in resolve rate (points)", value = cc$mae))
  p4 <- ggplot(cl, aes(tasks, value, colour = method)) + geom_line() + geom_point() +
    facet_wrap(~what, scales = "free_y") + scale_x_continuous(breaks = c(10, 25, 50, 100)) +
    scale_colour_manual(values = c(Adaptive = "#1c5cab", Random = "#c0302b")) +
    labs(x = "Tasks given", y = NULL, colour = NULL)
  save(p4, "fig-cat.pdf", h = 2.8)
}

# 5. Simulation
if (file.exists("results/sim.rds")) {
  s <- readRDS("results/sim.rds")
  s$cond <- sprintf("%d tasks, %.0f%% of pairs run", s$n_tasks, 100 * s$observed)
  sl <- rbind(data.frame(s[, c("cond", "sd_scaffold", "sd_agent")], what = "Model effects", v = s$cor_model),
              data.frame(s[, c("cond", "sd_scaffold", "sd_agent")], what = "Scaffold effects", v = s$cor_scaffold),
              data.frame(s[, c("cond", "sd_scaffold", "sd_agent")], what = "Unseen pairs", v = s$cor_unseen))
  sl$pair <- sprintf("Pair SD %.1f", sl$sd_agent)
  sa <- aggregate(v ~ cond + sd_scaffold + pair + what, sl, mean)
  p5 <- ggplot(sa, aes(v, cond, colour = factor(sd_scaffold), shape = pair)) + geom_point(size = 2.3, position = position_dodge(width = 0.5)) +
    facet_wrap(~what) + scale_colour_manual(values = c("#86b6ef", "#1c5cab"), name = "Scaffold SD") +
    labs(x = "Correlation with the true values", y = NULL, shape = NULL)
  save(p5, "fig-sim.pdf", h = 3)
}
