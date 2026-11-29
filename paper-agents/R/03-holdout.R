# Study 2b: Held-out agents. Five folds over runs; each fold refits M1 on the
# other runs, then (a) predicts held-out runs from their model and scaffold
# alone and (b) tests them adaptively with the fold's task difficulties.
if (file.exists("../DESCRIPTION")) suppressMessages(devtools::load_all("..", quiet = TRUE)) else library(mirtverse)
d <- readRDS("cache/swe.rds")
set.seed(2026)
agents <- unique(d$agent)
fold <- setNames(sample(rep(1:5, length.out = length(agents))), agents)
lengths <- c(10, 25, 50, 100)
pred_rows <- list(); cat_rows <- list()
for (f in 1:5) {
  t0 <- Sys.time()
  tr <- d[fold[d$agent] != f, ]; te <- d[fold[d$agent] == f, ]
  fit <- measure_agents(tr)
  b <- setNames(fit$tasks$difficulty, fit$tasks$task)
  task_rate <- tapply(tr$resolved, tr$task, mean)
  a_tr <- tr[!duplicated(tr$agent), ]
  rate_tr <- tapply(tr$resolved, tr$agent, mean)
  grand <- mean(rate_tr)
  m_rate <- tapply(rate_tr[a_tr$agent], a_tr$model, mean)
  s_rate <- tapply(rate_tr[a_tr$agent], a_tr$scaffold, mean)
  for (a in unique(te$agent)) {
    r <- te[te$agent == a, ]
    y <- setNames(r$resolved, r$task)
    mo <- r$model[1]; sc <- r$scaffold[1]
    seen_m <- mo %in% fit$models$model; seen_s <- sc %in% fit$scaffolds$scaffold
    pr <- predict(fit, data.frame(model = mo, scaffold = sc))
    p_irt <- plogis(pr$ability - b[names(y)])
    p_task <- pmin(pmax(task_rate[names(y)], 1e-3), 1 - 1e-3)
    ll <- function(p) -mean(y * log(p) + (1 - y) * log(1 - p))
    auc <- function(p) { if (length(unique(y)) < 2) return(NA); rk <- rank(p); n1 <- sum(y); (sum(rk[y == 1]) - n1 * (n1 + 1) / 2) / (n1 * (length(y) - n1)) }
    mr <- if (seen_m) m_rate[[mo]] else grand
    sr <- if (seen_s) s_rate[[sc]] else grand
    full <- eap_full(y, b[names(y)], mean(fit$agents$ability), sd(fit$agents$ability))
    pred_rows[[a]] <- data.frame(
      irt_theta = pr$ability, irt_se = pr$se, full_theta = full[["est"]], full_se = full[["se"]],
      fold = f, agent = a, model = mo, scaffold = sc, seen_model = seen_m, seen_scaffold = seen_s,
      pair_seen = pr$run, observed = mean(y), irt_rate = pr$resolve_rate,
      grand_rate = grand, model_rate = mr, additive_rate = min(1, max(0, mr + sr - grand)),
      logloss_irt = ll(p_irt), logloss_task = ll(p_task), auc_irt = auc(p_irt), auc_task = auc(p_task))
    # adaptive testing with the fold's difficulties
    rate_b <- function(th) mean(plogis(th - b))
    run <- agent_cat(fit, y, max_tasks = max(lengths), se_stop = 0, min_tasks = max(lengths))
    for (L in lengths) {
      h <- run$history[seq_len(L), ]
      rnd <- replicate(5, { s <- sample(names(y), L); c(mean(y[s]), eap_full(y[s], b[s], mean(fit$agents$ability), sd(fit$agents$ability))[["est"]]) })
      cat_rows[[paste(a, L)]] <- data.frame(
        fold = f, agent = a, tasks = L, observed = mean(y), full_theta = full[["est"]],
        cat_theta = h$ability[L], cat_rate = rate_b(h$ability[L]),
        rnd_theta = mean(rnd[2, ]), rnd_t1 = rnd[2, 1], rnd_t2 = rnd[2, 2], rnd_t3 = rnd[2, 3],
        rnd_t4 = rnd[2, 4], rnd_t5 = rnd[2, 5], rnd_rate_irt = mean(vapply(rnd[2, ], rate_b, 0)),
        rnd_rate_raw = mean(rnd[1, ]),
        rnd_abs_raw = mean(abs(rnd[1, ] - mean(y))),
        rnd_abs_irt = mean(abs(vapply(rnd[2, ], rate_b, 0) - mean(y))),
        rnd_theta_err = mean(abs(rnd[2, ] - full[["est"]])))
    }
  }
  message(sprintf("fold %d: %.1f min", f, as.numeric(difftime(Sys.time(), t0, units = "mins"))))
}
pred <- do.call(rbind, pred_rows); catr <- do.call(rbind, cat_rows)
saveRDS(list(pred = pred, cat = catr), "results/holdout.rds")
pred$group <- ifelse(pred$pair_seen, "pair seen", ifelse(pred$seen_model & pred$seen_scaffold, "model and scaffold seen",
               ifelse(pred$seen_model | pred$seen_scaffold, "one seen", "neither seen")))
mae <- function(x) mean(abs(x - pred$observed[i]))
out <- do.call(rbind, lapply(split(seq_len(nrow(pred)), pred$group), function(i) data.frame(
  group = pred$group[i[1]], n = length(i),
  mae_grand = mean(abs(pred$grand_rate[i] - pred$observed[i])),
  mae_model = mean(abs(pred$model_rate[i] - pred$observed[i])),
  mae_additive = mean(abs(pred$additive_rate[i] - pred$observed[i])),
  mae_irt = mean(abs(pred$irt_rate[i] - pred$observed[i])),
  ll_task = mean(pred$logloss_task[i]), ll_irt = mean(pred$logloss_irt[i]),
  auc_task = mean(pred$auc_task[i], na.rm = TRUE), auc_irt = mean(pred$auc_irt[i], na.rm = TRUE),
  coverage = mean(abs(pred$irt_theta[i] - pred$full_theta[i]) <= 1.96 * sqrt(pred$irt_se[i]^2 + pred$full_se[i]^2)))))
print(out, digits = 3)
ct <- do.call(rbind, lapply(split(catr, catr$tasks), function(z) data.frame(
  tasks = z$tasks[1],
  cor_cat_full = cor(z$cat_theta, z$full_theta),
  cor_rnd_full = mean(sapply(paste0("rnd_t", 1:5), function(v) cor(z[[v]], z$full_theta))),
  mae_rate_cat = mean(abs(z$cat_rate - z$observed)), mae_rate_rnd_irt = mean(z$rnd_abs_irt),
  mae_rate_rnd_raw = mean(z$rnd_abs_raw))))
print(ct, digits = 3)
