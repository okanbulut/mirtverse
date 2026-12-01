#' Read SWE-bench style agent runs
#'
#' Reads the per-task results of AI agent runs from a local copy of the
#' SWE-bench experiments repository (<https://github.com/SWE-bench/experiments>)
#' into one row per run and task, ready for [measure_agents()]. Each run is an
#' *agent*: A language model inside a scaffold (the program that gives the
#' model its tools, prompts and retries).
#'
#' Clone the repository first; only the `evaluation` folder is needed:
#' `git clone --depth 1 --filter=blob:none --sparse https://github.com/SWE-bench/experiments`,
#' then `git sparse-checkout set evaluation/verified`.
#'
#' @param path the folder of the cloned repository, or its `evaluation/<split>`
#'   folder.
#' @param split the benchmark split: `"verified"` (500 tasks), `"lite"`,
#'   `"test"` or `"multimodal"`.
#' @return A tibble with one row per run and task: `agent` (the run's folder
#'   name), `name`, `model`, `scaffold`, `task`, `repo` (the repository the
#'   task comes from) and `resolved` (1 if the agent's patch passed the
#'   task's tests, else 0). A task a run did not submit counts as unresolved,
#'   as on the SWE-bench leaderboard.
#' @family agent psychometrics
#' @export
#' @examples
#' \dontrun{
#' runs <- read_swebench("~/experiments")
#' fit <- measure_agents(runs, features = "repo")
#' }
read_swebench <- function(path, split = c("verified", "lite", "test", "multimodal")) {
  split <- match.arg(split)
  if (!requireNamespace("yaml", quietly = TRUE))
    stop("read_swebench() needs the yaml package: install.packages(\"yaml\").", call. = FALSE)
  path <- path.expand(path)
  dir <- if (dir.exists(file.path(path, "evaluation", split))) file.path(path, "evaluation", split) else path
  runs <- list.dirs(dir, recursive = FALSE, full.names = TRUE)
  if (!length(runs)) stop("No runs found in ", dir, ".", call. = FALSE)
  tag <- function(x) {
    x <- unlist(x)
    if (is.null(x) || !length(x)) NA_character_ else paste(as.character(x), collapse = " + ")
  }
  out <- list(); universe <- character()
  for (r in runs) {
    mf <- file.path(r, "metadata.yaml")
    rf <- file.path(r, "results", "results.json")
    pf <- file.path(r, "per_instance_details.json")
    if (!file.exists(mf) || !(file.exists(rf) || file.exists(pf))) next
    md <- tryCatch(yaml::read_yaml(mf), error = function(e) NULL)
    if (is.null(md)) next
    if (file.exists(rf)) {
      res <- jsonlite::fromJSON(rf)
      seen <- unique(as.character(unlist(res)))
      solved <- as.character(unlist(res$resolved))
    } else {
      res <- jsonlite::fromJSON(pf, simplifyVector = FALSE)
      seen <- names(res)
      solved <- seen[vapply(res, function(z) isTRUE(z$resolved), logical(1))]
    }
    universe <- union(universe, seen)
    out[[basename(r)]] <- list(name = tag(md$info$name), model = tag(md$tags$model),
                               scaffold = tag(md$tags$agent), solved = solved)
  }
  if (!length(out)) stop("No runs with metadata.yaml and results found in ", dir, ".", call. = FALSE)
  universe <- sort(universe)
  rows <- lapply(names(out), function(a) {
    o <- out[[a]]
    data.frame(agent = a, name = o$name %|na|% a, model = o$model %|na|% "unknown",
               scaffold = o$scaffold %|na|% "unknown", task = universe,
               resolved = as.integer(universe %in% o$solved), stringsAsFactors = FALSE)
  })
  d <- do.call(rbind, rows)
  d$repo <- sub("__.*$", "", d$task)
  tibble::as_tibble(d[, c("agent", "name", "model", "scaffold", "task", "repo", "resolved")])
}

`%|na|%` <- function(a, b) if (is.null(a) || is.na(a)) b else a

#' Simulate agent runs with known abilities
#'
#' Simulates which tasks each agent resolves when agents are language models
#' crossed with scaffolds, so that [measure_agents()], [predict.mv_agent_irt()]
#' and [agent_cat()] can be checked against the truth. Not every model is run
#' in every scaffold, as on real leaderboards.
#'
#' @param n_models,n_scaffolds,n_tasks numbers of models, scaffolds and tasks.
#' @param sd_model,sd_scaffold,sd_agent,sd_task standard deviations (logits)
#'   of model ability, scaffold gain, the agent-specific part of ability and
#'   the task difficulty left after the task features.
#' @param size_effect,repo_effects how much harder a task is per standard
#'   deviation of its patch size (`size`) and in each repository (`repo`), in
#'   logits.
#' @param observed the share of model and scaffold pairs that were run.
#' @param seed a random seed.
#' @return A list with `results` (one row per agent and task, as from
#'   [read_swebench()]), `tasks` (the task features) and `truth` (the true
#'   model, scaffold, agent and task parameters, with `pairs`: Every model and
#'   scaffold pair, run or not, with its true ability and resolve rate).
#' @family agent psychometrics
#' @export
#' @examples
#' sim <- sim_agents(seed = 1)
#' head(sim$results)
sim_agents <- function(n_models = 12, n_scaffolds = 5, n_tasks = 200,
                       sd_model = 1, sd_scaffold = 0.6, sd_agent = 0.2, sd_task = 1.2,
                       size_effect = 0.6, repo_effects = c(alpha = 0, beta = 0.8, gamma = -0.5),
                       observed = 0.5, seed = NULL) {
  if (!is.null(seed)) set.seed(seed)
  models <- data.frame(model = sprintf("model-%02d", seq_len(n_models)),
                       ability = stats::rnorm(n_models, 0, sd_model))
  scaffolds <- data.frame(scaffold = paste0("scaffold-", LETTERS[seq_len(n_scaffolds)]),
                          gain = stats::rnorm(n_scaffolds, 0, sd_scaffold))
  pairs <- expand.grid(model = models$model, scaffold = scaffolds$scaffold, stringsAsFactors = FALSE)
  run <- logical(nrow(pairs))
  # every model and every scaffold is run at least once
  run[match(models$model, pairs$model)] <- TRUE
  run[match(scaffolds$scaffold, pairs$scaffold) + (seq_len(n_scaffolds) - 1) %% n_models] <- TRUE
  extra <- max(0, round(observed * nrow(pairs)) - sum(run))
  if (extra) run[sample(which(!run), min(extra, sum(!run)))] <- TRUE
  pairs$run <- run
  pairs$agent_effect <- stats::rnorm(nrow(pairs), 0, sd_agent)
  pairs$ability <- models$ability[match(pairs$model, models$model)] +
    scaffolds$gain[match(pairs$scaffold, scaffolds$scaffold)] + pairs$agent_effect

  tasks <- data.frame(task = sprintf("task-%03d", seq_len(n_tasks)),
                      repo = sample(names(repo_effects), n_tasks, replace = TRUE),
                      size = round(stats::rnorm(n_tasks), 2), stringsAsFactors = FALSE)
  tasks$difficulty <- size_effect * tasks$size + unname(repo_effects[tasks$repo]) +
    stats::rnorm(n_tasks, 0, sd_task)
  pairs$resolve_rate <- vapply(pairs$ability, function(a) mean(stats::plogis(a - tasks$difficulty)), 0)
  pairs$agent <- paste(pairs$model, pairs$scaffold, sep = " / ")

  ag <- pairs[pairs$run, ]
  res <- expand.grid(i = seq_len(nrow(ag)), j = seq_len(n_tasks))
  pr <- stats::plogis(ag$ability[res$i] - tasks$difficulty[res$j])
  results <- tibble::tibble(agent = ag$agent[res$i], model = ag$model[res$i],
                            scaffold = ag$scaffold[res$i], task = tasks$task[res$j],
                            repo = tasks$repo[res$j], size = tasks$size[res$j],
                            resolved = stats::rbinom(length(pr), 1, pr))
  results <- results[order(results$agent, results$task), ]
  list(results = results,
       tasks = tibble::as_tibble(tasks[, c("task", "repo", "size")]),
       truth = list(models = tibble::as_tibble(models), scaffolds = tibble::as_tibble(scaffolds),
                    tasks = tibble::as_tibble(tasks),
                    pairs = tibble::as_tibble(pairs[, c("agent", "model", "scaffold", "run",
                                                         "ability", "resolve_rate")]),
                    size_effect = size_effect, repo_effects = repo_effects))
}

#' Measure AI agents with item response theory
#'
#' Treats benchmark tasks as test items and AI agents as test takers. One
#' explanatory item response model, fitted with the eirm package, splits each
#' agent's ability into the part that comes from its language model, the part
#' that comes from its scaffold and what is left for that pair, and explains
#' task difficulty with task features:
#'
#' \deqn{\mathrm{logit}\,P(\text{agent } a \text{ resolves task } j) =
#'   \theta_{m(a)} + \gamma_{s(a)} + \delta_a - b_j,}
#'
#' with \eqn{b_j = -(\mu + x_j'\beta + u_j)}: Model ability \eqn{\theta}, scaffold
#' gain \eqn{\gamma}, agent residual \eqn{\delta} and task residual \eqn{u} are
#' crossed random effects; task features \eqn{x_j} are fixed effects. With no
#' `model` or `scaffold` column, this is the Rasch model with agents as people.
#'
#' Abilities and difficulties are on one logit scale, so an agent whose
#' ability equals a task's difficulty resolves it half the time. A difference
#' of 1 logit between two agents is the same on every task, unlike a
#' difference in resolve rates, which shrinks for very easy and very hard
#' tasks.
#'
#' @param results a data frame with one row per agent and task, such as from
#'   [read_swebench()] or [sim_agents()].
#' @param features names of task feature columns in `results` (or `tasks`)
#'   that may explain difficulty, such as `"repo"` or patch size. Numeric
#'   features are entered as they are; others as factors.
#' @param tasks an optional data frame of task features with a column named
#'   as `task`.
#' @param agent,task,score,model,scaffold column names. `score` is 1 when the
#'   agent resolved the task and 0 when it did not. Set `model` or `scaffold`
#'   to `NULL` when the data have no such column.
#' @return An `mv_agent_irt` object: A list with `agents` (resolve rate,
#'   ability, and `se`: The standard error of the ability given the agent's
#'   own results), `tasks` (difficulty), `models` and
#'   `scaffolds` (their effects), `variance` (how much of the spread in
#'   ability comes from models, scaffolds and pairs, and the task spread),
#'   `effects` (feature effects on difficulty, in logits; positive = harder),
#'   `reliability` and `fit` (the [lme4::glmer()] model). Use `tidy()`,
#'   `glance()`, `predict()` and `autoplot()` on it.
#' @references De Boeck, P., & Wilson, M. (Eds.). (2004). *Explanatory item
#'   response models*. Springer.
#'
#'   Bulut, O., Gorgun, G., & Yildirim-Erbasli, S. N. (2021). Estimating
#'   explanatory extensions of dichotomous and polytomous Rasch models: The
#'   eirm package in R. *Psych, 3*(3), 308-321.
#'
#'   Bulut, O. (2026). Model or Scaffold? Decomposing the ability of AI coding
#'   agents with explanatory item response theory. *arXiv:2611.41619*.
#'   <https://arxiv.org/abs/2611.41619>
#' @family agent psychometrics
#' @export
#' @examples
#' \donttest{
#' if (requireNamespace("eirm", quietly = TRUE)) {
#'   sim <- sim_agents(n_models = 8, n_scaffolds = 3, n_tasks = 80, seed = 1)
#'   fit <- measure_agents(sim$results, features = c("repo", "size"))
#'   fit
#'   autoplot(fit)
#' }
#' }
measure_agents <- function(results, features = NULL, tasks = NULL, agent = "agent",
                           task = "task", score = "resolved", model = "model",
                           scaffold = "scaffold") {
  if (!requireNamespace("eirm", quietly = TRUE) || !requireNamespace("lme4", quietly = TRUE))
    stop("measure_agents() needs the eirm package: install.packages(\"eirm\").", call. = FALSE)
  results <- as.data.frame(results)
  need <- c(agent, task, score, model, scaffold)
  miss <- setdiff(need, names(results))
  if (length(miss)) stop("Column(s) not found in `results`: ", paste(miss, collapse = ", "),
                         ". Set `model` or `scaffold` to NULL if the data have none.", call. = FALSE)
  if (!is.null(tasks)) {
    tasks <- as.data.frame(tasks)
    if (!task %in% names(tasks)) stop("`tasks` needs a `", task, "` column.", call. = FALSE)
    add <- setdiff(names(tasks), names(results))
    results <- cbind(results, tasks[match(results[[task]], tasks[[task]]), add, drop = FALSE])
  }
  miss <- setdiff(features, names(results))
  if (length(miss)) stop("Feature(s) not found: ", paste(miss, collapse = ", "), call. = FALSE)

  y <- results[[score]]
  if (is.logical(y)) y <- as.integer(y)
  if (!all(y[!is.na(y)] %in% c(0, 1))) stop("`", score, "` must be 0/1 or TRUE/FALSE.", call. = FALSE)
  long <- data.frame(y = y, agent = factor(results[[agent]]), task = factor(results[[task]]))
  if (!is.null(model)) long$model <- factor(results[[model]])
  if (!is.null(scaffold)) long$scaffold <- factor(results[[scaffold]])
  fnames <- make.names(features, unique = TRUE)
  for (k in seq_along(features)) {
    v <- results[[features[k]]]
    long[[fnames[k]]] <- if (is.numeric(v)) v else factor(v)
  }
  long <- long[stats::complete.cases(long), , drop = FALSE]
  if (dplyr_free_any_dup(long$agent, long$task))
    stop("Each agent should have at most one row per task.", call. = FALSE)
  if (nlevels(droplevels(long$agent)) < 3) stop("Need at least 3 agents.", call. = FALSE)

  # a grouping factor with one level per agent adds nothing but a fitting problem
  groups <- c(model = !is.null(model) && nlevels(long$model) > 1 && nlevels(long$model) < nlevels(long$agent),
              scaffold = !is.null(scaffold) && nlevels(long$scaffold) > 1 && nlevels(long$scaffold) < nlevels(long$agent))
  re <- c(if (groups[["model"]]) "(1|model)", if (groups[["scaffold"]]) "(1|scaffold)",
          "(1|agent)", "(1|task)")
  rhs <- paste(c("1", fnames, re), collapse = " + ")
  form <- paste("y ~", rhs)
  # nloptwrap is several times faster than eirm's default optimizer on
  # benchmark-sized data, with the same estimates
  ctrl <- lme4::glmerControl(optimizer = "nloptwrap", calc.derivs = FALSE)
  fit <- suppressMessages(suppressWarnings(eirm::eirm(form, data = long, control = ctrl)))$model

  b <- lme4::fixef(fit)
  rn <- lme4::ranef(fit, condVar = TRUE)
  getre <- function(grp) {
    r <- rn[[grp]]
    if (is.null(r)) return(NULL)
    pv <- attr(r, "postVar")
    data.frame(level = rownames(r), effect = r[, 1], se = sqrt(pv[1, 1, ]), stringsAsFactors = FALSE)
  }
  re_agent <- getre("agent"); re_task <- getre("task")
  re_model <- getre("model"); re_scaf <- getre("scaffold")

  # one row per agent
  key <- unique(data.frame(agent = as.character(long$agent),
                           model = if (groups[["model"]]) as.character(long$model) else NA_character_,
                           scaffold = if (groups[["scaffold"]]) as.character(long$scaffold) else NA_character_,
                           stringsAsFactors = FALSE))
  if (anyDuplicated(key$agent))
    stop("Each agent should have one model and one scaffold.", call. = FALSE)
  if (!is.null(model) && !groups[["model"]]) key$model <- as.character(long$model[match(key$agent, long$agent)])
  if (!is.null(scaffold) && !groups[["scaffold"]]) key$scaffold <- as.character(long$scaffold[match(key$agent, long$agent)])
  pick <- function(tab, lev, col) if (is.null(tab)) rep(0, length(lev)) else tab[[col]][match(lev, tab$level)]
  ab <- pick(re_agent, key$agent, "effect") +
    (if (groups[["model"]]) pick(re_model, key$model, "effect") else 0) +
    (if (groups[["scaffold"]]) pick(re_scaf, key$scaffold, "effect") else 0)
  rate <- tapply(long$y, long$agent, mean)
  nt <- tapply(long$y, long$agent, length)
  agents <- tibble::tibble(agent = key$agent, model = key$model, scaffold = key$scaffold,
                           n_tasks = as.integer(nt[key$agent]), resolve_rate = as.numeric(rate[key$agent]),
                           ability = ab, se = NA_real_)
  if (is.null(model)) agents$model <- NULL
  if (is.null(scaffold)) agents$scaffold <- NULL
  agents <- agents[order(-agents$ability), ]

  # one row per task: difficulty = -(intercept + features + task effect)
  tk <- long[!duplicated(long$task), c("task", fnames), drop = FALSE]
  X <- stats::model.matrix(stats::as.formula(paste("~", paste(c("1", fnames), collapse = " + "))), tk)
  fixed_part <- drop(X[, names(b), drop = FALSE] %*% b)
  tk_rate <- tapply(long$y, long$task, mean)
  tasks_out <- tibble::tibble(task = as.character(tk$task),
                              n_agents = as.integer(tapply(long$y, long$task, length)[as.character(tk$task)]),
                              resolve_rate = as.numeric(tk_rate[as.character(tk$task)]),
                              difficulty = -(fixed_part + pick(re_task, as.character(tk$task), "effect")),
                              se = pick(re_task, as.character(tk$task), "se"),
                              explained = -fixed_part)
  for (k in seq_along(features)) tasks_out[[features[k]]] <- tk[[fnames[k]]]
  tasks_out <- tasks_out[order(tasks_out$difficulty), ]

  # standard error of each agent's ability from its own results, given the
  # task difficulties (the posterior SD with the agents' ability distribution
  # as the prior)
  bj <- stats::setNames(tasks_out$difficulty, tasks_out$task)
  by_agent <- split(long[, c("task", "y")], as.character(long$agent))
  agents$se <- vapply(agents$agent, function(a) {
    r <- by_agent[[a]]
    eap_full(r$y, bj[as.character(r$task)], mean(agents$ability), stats::sd(agents$ability))[["se"]]
  }, 0)

  tab_re <- function(tab, nm) if (is.null(tab)) NULL else {
    n <- tapply(long$agent, long[[nm]], function(z) length(unique(z)))
    out <- tibble::tibble(level = tab$level, n_agents = as.integer(n[tab$level]),
                          effect = tab$effect, se = tab$se)
    names(out)[1] <- nm
    out[order(-out$effect), ]
  }
  vc <- as.data.frame(lme4::VarCorr(fit))
  v <- function(g) if (g %in% vc$grp) vc$vcov[vc$grp == g][1] else NA_real_
  comp <- c(model = "Language model", scaffold = "Scaffold", agent = "Model and scaffold pair")
  variance <- tibble::tibble(component = c(unname(comp[c(names(groups)[groups], "agent")]), "Tasks (after features)"),
                             group = c(names(groups)[groups], "agent", "task"),
                             variance = c(vapply(c(names(groups)[groups], "agent"), v, 0), v("task")))
  ab_var <- sum(variance$variance[variance$group != "task"])
  variance$share_of_ability <- ifelse(variance$group == "task", NA_real_, variance$variance / ab_var)

  effects <- NULL
  fx <- setdiff(names(b), "(Intercept)")
  if (length(fx)) {
    se <- sqrt(diag(as.matrix(stats::vcov(fit))))[fx]
    lab <- fx
    for (k in seq_along(features)) {
      hit <- startsWith(fx, fnames[k]) & !is.numeric(long[[fnames[k]]])
      lab[hit] <- paste0(features[k], ": ", substring(fx[hit], nchar(fnames[k]) + 1))
    }
    effects <- tibble::tibble(term = lab, difficulty = -unname(b[fx]), se = unname(se))
    effects$z <- effects$difficulty / effects$se
    effects$p.value <- 2 * stats::pnorm(-abs(effects$z))
  }
  # how much of the task spread the features explain (variance of b_j)
  base_var <- NA_real_
  if (length(fx)) base_var <- stats::var(tasks_out$explained) / (stats::var(tasks_out$explained) + v("task"))

  structure(list(agents = agents, tasks = tasks_out, models = tab_re(re_model, "model"),
                 scaffolds = tab_re(re_scaf, "scaffold"), variance = variance, effects = effects,
                 intercept = unname(b[["(Intercept)"]]), task_var = v("task"),
                 features_r2 = base_var,
                 reliability = stats::var(agents$ability) / (stats::var(agents$ability) + mean(agents$se^2)),
                 features = features, groups = groups, formula = form, fit = fit,
                 n = c(agents = nrow(agents), tasks = nrow(tasks_out), responses = nrow(long))),
            class = "mv_agent_irt")
}

dplyr_free_any_dup <- function(a, b) anyDuplicated(paste(a, b, sep = "\r")) > 0

#' @export
print.mv_agent_irt <- function(x, ...) {
  cat(sprintf("<mv_agent_irt> %d agents, %d tasks, %d results\n",
              x$n[["agents"]], x$n[["tasks"]], x$n[["responses"]]))
  cat("Model:", x$formula, "\n")
  cat(sprintf("Agent reliability: %.2f\n", x$reliability))
  vv <- x$variance[x$variance$group != "task", ]
  if (nrow(vv) > 1) {
    cat("Where ability differences come from:\n")
    for (i in seq_len(nrow(vv)))
      cat(sprintf("  %-26s %3.0f%%\n", vv$component[i], 100 * vv$share_of_ability[i]))
  }
  if (!is.null(x$effects)) {
    cat(sprintf("Task features explain %.0f%% of task difficulty.\n", 100 * x$features_r2))
    for (i in seq_len(nrow(x$effects)))
      cat(sprintf("  %-26s %+.2f logits (SE %.2f)\n", x$effects$term[i], x$effects$difficulty[i], x$effects$se[i]))
  }
  cat("Top agents:\n")
  top <- utils::head(x$agents, 5)
  for (i in seq_len(nrow(top)))
    cat(sprintf("  %-40s ability %+.2f (SE %.2f), resolved %.0f%%\n", substr(top$agent[i], 1, 40),
                top$ability[i], top$se[i], 100 * top$resolve_rate[i]))
  invisible(x)
}

#' @export
tidy.mv_agent_irt <- function(x, what = c("agents", "tasks", "models", "scaffolds", "variance", "effects"), ...) {
  what <- match.arg(what)
  x[[what]]
}

#' @export
glance.mv_agent_irt <- function(x, ...) {
  tibble::tibble(agents = x$n[["agents"]], tasks = x$n[["tasks"]], responses = x$n[["responses"]],
                 reliability = x$reliability, features_r2 = x$features_r2,
                 AIC = stats::AIC(x$fit), BIC = stats::BIC(x$fit))
}

#' Predict agents that were never run
#'
#' Predicts the ability and resolve rate of model and scaffold pairs from a
#' [measure_agents()] fit, including pairs that were never run together: A
#' new pair's ability is its model's effect plus its scaffold's effect. A
#' model or scaffold the fit has not seen counts as average, with a wider
#' standard error.
#'
#' @param object an `mv_agent_irt` object from [measure_agents()].
#' @param newdata a data frame with `model` and `scaffold` columns. By
#'   default, every model and scaffold pair in the fit.
#' @param tasks the tasks the resolve rate is averaged over, as task names.
#'   Defaults to all tasks in the fit.
#' @param ... not used.
#' @return `newdata` with `run` (whether the pair is in the data), `ability`,
#'   `se` and `resolve_rate`: The expected share of `tasks` the pair resolves.
#' @family agent psychometrics
#' @export
predict.mv_agent_irt <- function(object, newdata = NULL, tasks = NULL, ...) {
  g <- object$groups
  if (!any(g)) stop("Predicting new agents needs a fit with `model` or `scaffold` effects.", call. = FALSE)
  if (is.null(newdata)) {
    newdata <- expand.grid(model = if (g[["model"]]) object$models$model else NA_character_,
                           scaffold = if (g[["scaffold"]]) object$scaffolds$scaffold else NA_character_,
                           stringsAsFactors = FALSE)
  }
  newdata <- as.data.frame(newdata, stringsAsFactors = FALSE)
  vc <- object$variance
  lookup <- function(tab, col, lev, grp) {
    if (!g[[grp]]) return(list(e = rep(0, length(lev)), s2 = rep(0, length(lev))))
    if (!col %in% names(newdata)) stop("`newdata` needs a `", col, "` column.", call. = FALSE)
    i <- match(as.character(lev), tab[[col]])
    v <- vc$variance[vc$group == grp]
    list(e = ifelse(is.na(i), 0, tab$effect[i]), s2 = ifelse(is.na(i), v, tab$se[i]^2))
  }
  m <- lookup(object$models, "model", newdata$model, "model")
  s <- lookup(object$scaffolds, "scaffold", newdata$scaffold, "scaffold")
  v_agent <- vc$variance[vc$group == "agent"]
  ag <- object$agents
  pair_key <- function(mm, ss) paste(if (g[["model"]]) mm else "", if (g[["scaffold"]]) ss else "", sep = "\r")
  known <- match(pair_key(newdata$model, newdata$scaffold), pair_key(ag$model, ag$scaffold))
  newdata$run <- !is.na(known)
  newdata$ability <- m$e + s$e
  newdata$se <- sqrt(m$s2 + s$s2 + v_agent)
  # a pair that was run: use its own estimate
  newdata$ability[newdata$run] <- ag$ability[known[newdata$run]]
  newdata$se[newdata$run] <- ag$se[known[newdata$run]]
  b <- object$tasks$difficulty
  if (!is.null(tasks)) b <- b[object$tasks$task %in% tasks]
  # expected rate integrates over the uncertainty in ability
  q <- c(-1.5, -0.5, 0.5, 1.5); w <- stats::dnorm(q); w <- w / sum(w)
  newdata$resolve_rate <- mapply(function(a, se) sum(w * vapply(a + q * se, function(t) mean(stats::plogis(t - b)), 0)),
                                 newdata$ability, newdata$se)
  newdata <- newdata[order(-newdata$ability), ]
  rownames(newdata) <- NULL
  tibble::as_tibble(newdata)
}

#' Test a new agent adaptively
#'
#' Estimates a new agent's ability from a small set of tasks chosen one at a
#' time, as in computerized adaptive testing: Each next task is the one whose
#' difficulty is closest to the agent's current estimated ability, where it
#' gives the most information. Task difficulties come from a
#' [measure_agents()] fit, so the new agent lands on the same scale as the
#' agents already measured.
#'
#' @param object an `mv_agent_irt` object from [measure_agents()].
#' @param answer how to run a task: A function that takes a task name and
#'   returns 1 if the agent resolved it and 0 if not (for example, one that
#'   runs the agent on that task), or a named vector of results already known,
#'   one per task.
#' @param max_tasks the most tasks to run.
#' @param se_stop stop once the standard error of ability is at most this.
#' @param min_tasks run at least this many tasks.
#' @param select `"adaptive"` (the default) or `"random"` (for comparison).
#' @param verbose print each step.
#' @return An `mv_agent_cat` object: `ability`, `se`, `resolve_rate` (the
#'   expected share of all the fit's tasks the agent resolves, with
#'   `resolve_rate_ci`), `rank` (where it would place among the measured
#'   agents) and `history` (each task run, the result and the estimate after
#'   it).
#' @references Polo, F. M., et al. (2024). tinyBenchmarks: Evaluating LLMs
#'   with fewer examples. *Proceedings of ICML*.
#'
#'   Hofmann, V., et al. (2025). Fluid language model benchmarking.
#'   *arXiv:2509.11106*.
#' @family agent psychometrics
#' @export
#' @examples
#' \donttest{
#' if (requireNamespace("eirm", quietly = TRUE)) {
#'   sim <- sim_agents(n_models = 8, n_scaffolds = 3, n_tasks = 80, seed = 1)
#'   fit <- measure_agents(sim$results)
#'   # a new agent of ability 1 logit, answering tasks as they come
#'   b <- setNames(fit$tasks$difficulty, fit$tasks$task)
#'   run_task <- function(task) rbinom(1, 1, plogis(1 - b[[task]]))
#'   agent_cat(fit, run_task, max_tasks = 20)
#' }
#' }
agent_cat <- function(object, answer, max_tasks = 30, se_stop = 0.3, min_tasks = 5,
                      select = c("adaptive", "random"), verbose = FALSE) {
  stopifnot(inherits(object, "mv_agent_irt"))
  select <- match.arg(select)
  b_all <- stats::setNames(object$tasks$difficulty, object$tasks$task)
  if (is.function(answer)) {
    pool <- names(b_all)
    ask <- function(t) as.integer(answer(t))
  } else {
    if (is.null(names(answer))) stop("`answer` must be a function or a named vector of results.", call. = FALSE)
    answer <- answer[!is.na(answer)]
    pool <- intersect(names(b_all), names(answer))
    if (!length(pool)) stop("None of the names of `answer` are tasks in the fit.", call. = FALSE)
    ask <- function(t) as.integer(answer[[t]])
  }
  prior_sd <- stats::sd(object$agents$ability)
  if (!is.finite(prior_sd) || prior_sd <= 0) prior_sd <- 1
  st <- cat_state(prior_mean = mean(object$agents$ability), prior_sd = prior_sd)
  hist <- vector("list", min(max_tasks, length(pool)))
  used <- character()
  for (k in seq_along(hist)) {
    left <- setdiff(pool, used)
    t <- if (select == "random") left[sample.int(length(left), 1)] else
      left[which.min(abs(b_all[left] - st$est))]
    y <- ask(t)
    if (!y %in% c(0L, 1L)) stop("`answer` returned ", y, " for ", t, "; it must be 0 or 1.", call. = FALSE)
    used <- c(used, t)
    st <- cat_update(st, b_all[[t]], y)
    hist[[k]] <- data.frame(step = k, task = t, difficulty = b_all[[t]], resolved = y,
                            ability = st$est, se = st$se, stringsAsFactors = FALSE)
    if (verbose) cat(sprintf("%3d  %-36s b = %+.2f  %s  ability %+.2f (SE %.2f)\n", k, t, b_all[[t]],
                             if (y) "resolved  " else "unresolved", st$est, st$se))
    if (k >= min_tasks && st$se <= se_stop) break
  }
  hist <- do.call(rbind, hist[!vapply(hist, is.null, TRUE)])
  rate <- function(a) mean(stats::plogis(a - b_all))
  draws <- cat_draws(st)
  rr <- vapply(draws, rate, 0)
  structure(list(ability = st$est, se = st$se, resolve_rate = rate(st$est),
                 resolve_rate_ci = unname(stats::quantile(rr, c(0.025, 0.975))),
                 rank = sum(object$agents$ability > st$est) + 1L, n_agents = nrow(object$agents),
                 n_tasks = nrow(hist), pool = length(pool), select = select,
                 history = tibble::as_tibble(hist)),
            class = "mv_agent_cat")
}

# EAP from a whole set of results
eap_full <- function(y, b, prior_mean, prior_sd) {
  if (!is.finite(prior_sd) || prior_sd <= 0) prior_sd <- 1
  grid <- seq(prior_mean - 5 * prior_sd, prior_mean + 5 * prior_sd, length.out = 201)
  p <- stats::plogis(outer(grid, unname(b), "-"))
  lp <- drop(log(p) %*% y + log1p(-p) %*% (1 - y)) + stats::dnorm(grid, prior_mean, prior_sd, log = TRUE)
  w <- exp(lp - max(lp)); w <- w / sum(w)
  est <- sum(w * grid)
  c(est = est, se = sqrt(sum(w * (grid - est)^2)))
}

# EAP on a fixed grid
cat_state <- function(prior_mean = 0, prior_sd = 1) {
  grid <- seq(prior_mean - 5 * prior_sd, prior_mean + 5 * prior_sd, length.out = 201)
  lp <- stats::dnorm(grid, prior_mean, prior_sd, log = TRUE)
  cat_summarise(list(grid = grid, lp = lp))
}
cat_update <- function(st, b, y) {
  p <- stats::plogis(st$grid - b)
  st$lp <- st$lp + if (y == 1) log(p) else log1p(-p)
  cat_summarise(st)
}
cat_summarise <- function(st) {
  w <- exp(st$lp - max(st$lp)); w <- w / sum(w)
  st$w <- w
  st$est <- sum(w * st$grid)
  st$se <- sqrt(sum(w * (st$grid - st$est)^2))
  st
}
cat_draws <- function(st, n = 400) st$grid[sample.int(length(st$grid), n, replace = TRUE, prob = st$w)]

#' @export
print.mv_agent_cat <- function(x, ...) {
  cat(sprintf("<mv_agent_cat> %s testing: %d of %d tasks\n",
              if (x$select == "adaptive") "Adaptive" else "Random", x$n_tasks, x$pool))
  cat(sprintf("Ability: %+.2f (SE %.2f)\n", x$ability, x$se))
  cat(sprintf("Expected resolve rate on all tasks: %.0f%% (95%% interval %.0f%% to %.0f%%)\n",
              100 * x$resolve_rate, 100 * x$resolve_rate_ci[1], 100 * x$resolve_rate_ci[2]))
  cat(sprintf("Would rank %d of %d measured agents.\n", x$rank, x$n_agents + 1L))
  invisible(x)
}

#' Check how few tasks adaptive testing needs
#'
#' Replays adaptive testing ([agent_cat()]) for every agent in a
#' [measure_agents()] fit, using the agent's own results, and compares the
#' ability from a short test with the ability from all tasks. Random task
#' sets of the same length are the baseline. This shows how many tasks a new
#' agent needs before its estimate is close to what the full benchmark would
#' give.
#'
#' The check reuses the agents that set the task difficulties, so it is a
#' little optimistic; with enough agents, the difference is small.
#'
#' @param object an `mv_agent_irt` object from [measure_agents()].
#' @param results the data used to fit `object`.
#' @param lengths test lengths to try.
#' @param agent,task,score column names in `results`.
#' @param seed a random seed for the random task sets.
#' @return An `mv_agent_cat_check` object: A tibble with, for each test
#'   length and method, the correlation and root mean squared difference
#'   between short-test and full-test abilities and the mean absolute error
#'   of the predicted resolve rate. Use `autoplot()` on it.
#' @family agent psychometrics
#' @export
#' @examples
#' \donttest{
#' if (requireNamespace("eirm", quietly = TRUE)) {
#'   sim <- sim_agents(n_models = 8, n_scaffolds = 3, n_tasks = 80, seed = 1)
#'   fit <- measure_agents(sim$results)
#'   agent_cat_check(fit, sim$results, lengths = c(5, 10, 20))
#' }
#' }
agent_cat_check <- function(object, results, lengths = c(10, 25, 50, 100), agent = "agent",
                            task = "task", score = "resolved", seed = NULL) {
  stopifnot(inherits(object, "mv_agent_irt"))
  if (!is.null(seed)) set.seed(seed)
  results <- as.data.frame(results)
  lengths <- sort(unique(lengths[lengths < object$n[["tasks"]]]))
  if (!length(lengths)) stop("`lengths` must be shorter than the number of tasks.", call. = FALSE)
  b <- stats::setNames(object$tasks$difficulty, object$tasks$task)
  ids <- object$agents$agent
  full <- numeric(length(ids))
  est <- array(NA_real_, c(length(ids), length(lengths), 2),
               dimnames = list(NULL, NULL, c("adaptive", "random")))
  prior_sd <- stats::sd(object$agents$ability)
  for (i in seq_along(ids)) {
    r <- results[results[[agent]] == ids[i], ]
    y <- stats::setNames(as.integer(r[[score]]), r[[task]])
    y <- y[!is.na(y) & names(y) %in% names(b)]
    full[i] <- eap_full(y, b[names(y)], mean(object$agents$ability), prior_sd)[["est"]]
    for (m in c("adaptive", "random")) {
      run <- suppressWarnings(agent_cat(object, y, max_tasks = max(lengths), se_stop = 0,
                                        min_tasks = max(lengths), select = m))
      h <- run$history
      est[i, , m] <- h$ability[pmin(lengths, nrow(h))]
    }
  }
  rate <- function(a) vapply(a, function(z) mean(stats::plogis(z - b)), 0)
  full_rate <- rate(full)
  out <- do.call(rbind, lapply(c("adaptive", "random"), function(m) do.call(rbind, lapply(seq_along(lengths), function(k) {
    e <- est[, k, m]
    data.frame(method = m, tasks = lengths[k], correlation = stats::cor(e, full),
               rank_correlation = stats::cor(e, full, method = "spearman"),
               rmse = sqrt(mean((e - full)^2)), rate_error = mean(abs(rate(e) - full_rate)))
  }))))
  out <- tibble::as_tibble(out)
  attr(out, "n_tasks") <- object$n[["tasks"]]
  class(out) <- c("mv_agent_cat_check", class(out))
  out
}

#' Plot agent measurement results
#'
#' @param x an `mv_agent_irt` object from [measure_agents()].
#' @param type `"agents"`: Each agent's ability with a 95% interval;
#'   `"wright"`: Agents and tasks on one scale; `"variance"`: Where ability
#'   differences come from; `"effects"`: How task features change difficulty.
#' @param top show at most this many agents.
#' @param ... not used.
#' @return A ggplot object.
#' @family agent psychometrics
#' @export
gg_agents <- function(x, type = c("agents", "wright", "variance", "effects"), top = 30, ...) {
  stopifnot(inherits(x, "mv_agent_irt"))
  type <- match.arg(type)
  if (type == "agents") {
    d <- utils::head(x$agents, top)
    d$agent <- factor(d$agent, levels = rev(d$agent))
    d$lo <- d$ability - 1.96 * d$se; d$hi <- d$ability + 1.96 * d$se
    return(ggplot2::ggplot(d, ggplot2::aes(x = ability, y = agent)) +
      ggplot2::geom_errorbar(ggplot2::aes(xmin = lo, xmax = hi), width = 0,
                             orientation = "y", colour = mv_colours[["grey"]]) +
      ggplot2::geom_point(colour = mv_colours[["primary"]], size = 2) +
      ggplot2::labs(x = "Ability (logits), with 95% interval", y = NULL,
                    title = "Agent ability",
                    subtitle = sprintf("%d agents on %d tasks; reliability %.2f",
                                       x$n[["agents"]], x$n[["tasks"]], x$reliability)) +
      ggplot2::theme_minimal())
  }
  if (type == "wright") {
    d <- rbind(data.frame(side = "Agents", value = x$agents$ability),
               data.frame(side = "Tasks", value = x$tasks$difficulty))
    d$side <- factor(d$side, c("Agents", "Tasks"))
    return(ggplot2::ggplot(d, ggplot2::aes(x = value, fill = side)) +
      ggplot2::geom_histogram(bins = 30, colour = "white") +
      ggplot2::facet_wrap(~side, ncol = 1, scales = "free_y") +
      ggplot2::scale_fill_manual(values = c(Agents = mv_colours[["primary"]], Tasks = mv_colours[["warn"]]),
                                 guide = "none") +
      ggplot2::labs(x = "Ability and difficulty (logits)", y = "Count",
                    title = "Agents and tasks on one scale",
                    subtitle = "An agent resolves a task of equal difficulty half the time") +
      ggplot2::theme_minimal())
  }
  if (type == "variance") {
    d <- x$variance[x$variance$group != "task", ]
    if (nrow(d) < 2) stop("The fit has no model or scaffold effects to compare.", call. = FALSE)
    d$component <- factor(d$component, levels = rev(d$component))
    return(ggplot2::ggplot(d, ggplot2::aes(x = share_of_ability, y = component)) +
      ggplot2::geom_col(fill = mv_colours[["primary"]], width = 0.6) +
      ggplot2::geom_text(ggplot2::aes(label = sprintf("%.0f%%", 100 * share_of_ability)),
                         hjust = -0.15) +
      ggplot2::scale_x_continuous(labels = function(v) paste0(round(100 * v), "%"),
                                  limits = c(0, 1.08), expand = c(0, 0)) +
      ggplot2::labs(x = "Share of the variance in agent ability", y = NULL,
                    title = "Where agent ability comes from") +
      ggplot2::theme_minimal())
  }
  if (is.null(x$effects)) stop("The fit has no task features; use `features =` in measure_agents().", call. = FALSE)
  d <- x$effects
  d$term <- factor(d$term, levels = d$term[order(d$difficulty)])
  d$lo <- d$difficulty - 1.96 * d$se; d$hi <- d$difficulty + 1.96 * d$se
  d$harder <- d$difficulty > 0
  ggplot2::ggplot(d, ggplot2::aes(x = difficulty, y = term)) +
    ggplot2::geom_vline(xintercept = 0, colour = mv_colours[["grey"]]) +
    ggplot2::geom_errorbar(ggplot2::aes(xmin = lo, xmax = hi), width = 0,
                           orientation = "y", colour = mv_colours[["grey"]]) +
    ggplot2::geom_point(ggplot2::aes(colour = harder), size = 2.5) +
    ggplot2::scale_colour_manual(values = c(`TRUE` = mv_colours[["accent"]], `FALSE` = mv_colours[["good"]]),
                                 guide = "none") +
    ggplot2::labs(x = "Change in difficulty (logits): Right is harder", y = NULL,
                  title = "What makes tasks hard",
                  subtitle = sprintf("Task features explain %.0f%% of task difficulty", 100 * x$features_r2)) +
    ggplot2::theme_minimal()
}

#' @rdname gg_agents
#' @param object an `mv_agent_irt` or `mv_agent_cat_check` object.
#' @export
autoplot.mv_agent_irt <- function(object, ...) gg_agents(object, ...)

#' @rdname gg_agents
#' @export
autoplot.mv_agent_cat_check <- function(object, ...) {
  d <- as.data.frame(object)
  d$method <- ifelse(d$method == "adaptive", "Adaptive", "Random")
  ggplot2::ggplot(d, ggplot2::aes(x = tasks, y = correlation, colour = method)) +
    ggplot2::geom_line(linewidth = 1) +
    ggplot2::geom_point(size = 2) +
    ggplot2::scale_colour_manual(values = c(Adaptive = mv_colours[["primary"]], Random = mv_colours[["grey"]]),
                                 name = NULL) +
    ggplot2::labs(x = "Tasks run", y = "Correlation with the full benchmark",
                  title = "How many tasks a new agent needs",
                  subtitle = sprintf("Abilities from short tests vs all %d tasks", attr(object, "n_tasks"))) +
    ggplot2::theme_minimal() +
    ggplot2::theme(legend.position = "top")
}
