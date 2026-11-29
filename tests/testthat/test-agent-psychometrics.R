sim_fit <- function() {
  sim <- sim_agents(n_models = 6, n_scaffolds = 3, n_tasks = 60, seed = 11)
  list(sim = sim, fit = measure_agents(sim$results, features = c("repo", "size")))
}

test_that("sim_agents() crosses models and scaffolds and leaves some pairs out", {
  sim <- sim_agents(n_models = 6, n_scaffolds = 3, n_tasks = 40, observed = 0.5, seed = 1)
  expect_named(sim, c("results", "tasks", "truth"))
  pr <- sim$truth$pairs
  expect_equal(nrow(pr), 18)
  expect_true(any(!pr$run))
  expect_true(all(unique(pr$model) %in% pr$model[pr$run]))
  expect_true(all(unique(pr$scaffold) %in% pr$scaffold[pr$run]))
  expect_equal(nrow(sim$results), sum(pr$run) * 40)
  expect_true(all(sim$results$resolved %in% 0:1))
})

test_that("measure_agents() recovers abilities, difficulties and feature effects", {
  skip_on_cran()
  skip_if_not_installed("eirm")
  s <- sim_fit()
  fit <- s$fit; truth <- s$sim$truth
  expect_s3_class(fit, "mv_agent_irt")
  true_ab <- truth$pairs$ability[match(fit$agents$agent, truth$pairs$agent)]
  expect_gt(cor(fit$agents$ability, true_ab), 0.85)
  true_b <- truth$tasks$difficulty[match(fit$tasks$task, truth$tasks$task)]
  expect_gt(cor(fit$tasks$difficulty, true_b), 0.85)
  expect_equal(fit$effects$term, c("repo: beta", "repo: gamma", "size"))
  expect_gt(fit$effects$difficulty[fit$effects$term == "size"], 0)
  expect_equal(sort(fit$variance$group), sort(c("model", "scaffold", "agent", "task")))
  expect_equal(sum(fit$variance$share_of_ability, na.rm = TRUE), 1)
  expect_output(print(fit), "Where ability differences come from")
  expect_s3_class(glance(fit), "tbl_df")
  expect_identical(tidy(fit, "tasks"), fit$tasks)

  # predictions: every pair, and unseen ones close to the truth
  pr <- predict(fit)
  expect_equal(nrow(pr), 18)
  expect_true(any(!pr$run))
  key <- paste(pr$model, pr$scaffold)
  tp <- truth$pairs[match(key, paste(truth$pairs$model, truth$pairs$scaffold)), ]
  expect_gt(cor(pr$ability[!pr$run], tp$ability[!pr$run]), 0.7)
  expect_true(all(pr$resolve_rate > 0 & pr$resolve_rate < 1))
  new <- predict(fit, data.frame(model = "brand-new", scaffold = fit$scaffolds$scaffold[1]))
  expect_false(new$run)
  expect_gt(new$se, min(pr$se))

  for (ty in c("agents", "wright", "variance", "effects"))
    expect_s3_class(gg_agents(fit, ty), "ggplot")
})

test_that("measure_agents() works as a plain Rasch model without model or scaffold", {
  skip_on_cran()
  skip_if_not_installed("eirm")
  sim <- sim_agents(n_models = 5, n_scaffolds = 2, n_tasks = 30, seed = 3)
  fit <- measure_agents(sim$results, model = NULL, scaffold = NULL)
  expect_false(any(fit$groups))
  expect_null(fit$effects)
  expect_false("model" %in% names(fit$agents))
  expect_error(predict(fit), "model")
  expect_error(gg_agents(fit, "variance"), "no model or scaffold")
  expect_error(measure_agents(sim$results, model = "nope"), "not found")
})

test_that("agent_cat() tests a new agent adaptively", {
  skip_on_cran()
  skip_if_not_installed("eirm")
  fit <- sim_fit()$fit
  b <- stats::setNames(fit$tasks$difficulty, fit$tasks$task)
  set.seed(4)
  # a deterministic agent: resolves every task easier than 0.5
  run <- agent_cat(fit, function(t) as.integer(b[[t]] < 0.5), max_tasks = 20, se_stop = 0)
  expect_s3_class(run, "mv_agent_cat")
  expect_equal(run$n_tasks, 20)
  expect_lt(abs(run$ability - 0.5), 0.6)
  expect_true(all(diff(run$history$se) <= 1e-8))   # the SE never grows
  expect_output(print(run), "Adaptive testing")
  # stops early once the SE is small enough
  short <- agent_cat(fit, function(t) as.integer(b[[t]] < 0), max_tasks = 60, se_stop = 0.6)
  expect_lt(short$n_tasks, 60)
  # a named vector of known results
  y <- stats::setNames(as.integer(b < 0), names(b))
  kn <- agent_cat(fit, y, max_tasks = 10)
  expect_true(all(kn$history$task %in% names(y)))
  expect_error(agent_cat(fit, c(1, 0)), "named vector")
})

test_that("agent_cat_check() compares adaptive and random short tests", {
  skip_on_cran()
  skip_if_not_installed("eirm")
  s <- sim_fit()
  ck <- agent_cat_check(s$fit, s$sim$results, lengths = c(5, 15, 30), seed = 1)
  expect_s3_class(ck, "mv_agent_cat_check")
  expect_equal(nrow(ck), 6)
  expect_true(all(ck$correlation[ck$tasks == 30] > 0.7))
  expect_s3_class(ggplot2::autoplot(ck), "ggplot")
})

test_that("read_swebench() reads both result formats", {
  skip_if_not_installed("yaml")
  dir <- withr::local_tempdir()
  ev <- file.path(dir, "evaluation", "verified")
  a <- file.path(ev, "20250101_agent_a"); dir.create(file.path(a, "results"), recursive = TRUE)
  writeLines("info:\n  name: Agent A\ntags:\n  model:\n    - model-x\n  agent: scaffold-1\n",
             file.path(a, "metadata.yaml"))
  jsonlite::write_json(list(resolved = c("django__django-1", "astropy__astropy-2"),
                            no_generation = "sympy__sympy-3"),
                       file.path(a, "results", "results.json"))
  b <- file.path(ev, "20250102_agent_b"); dir.create(b, recursive = TRUE)
  writeLines("info:\n  name: Agent B\ntags:\n  model: [model-y, model-z]\n  agent: mini\n",
             file.path(b, "metadata.yaml"))
  jsonlite::write_json(list(`django__django-1` = list(resolved = FALSE, cost = 0.1),
                            `sympy__sympy-3` = list(resolved = TRUE, cost = 0.2)),
                       file.path(b, "per_instance_details.json"), auto_unbox = TRUE)
  d <- read_swebench(dir)
  expect_equal(nrow(d), 6)                      # 2 runs x 3 tasks
  expect_equal(sum(d$resolved[d$agent == "20250101_agent_a"]), 2)
  expect_equal(d$resolved[d$agent == "20250102_agent_b" & d$task == "sympy__sympy-3"], 1)
  expect_equal(unique(d$model[d$agent == "20250102_agent_b"]), "model-y + model-z")
  expect_setequal(unique(d$repo), c("django", "astropy", "sympy"))
  expect_error(read_swebench(withr::local_tempdir()), "No runs")
})
