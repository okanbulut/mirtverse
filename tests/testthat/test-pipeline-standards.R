std_p <- local({
  set.seed(8)
  a <- matrix(rlnorm(20, 0.2, 0.25)); d <- matrix(rnorm(20))
  dat <- simdata(a, d, 800, itemtype = "2PL")
  colnames(dat) <- sprintf("I%02d", 1:20)
  suppressWarnings(calibrate(add_responses(mv_pipeline("Standards", verbose = FALSE), dat),
                             model = "2PL"))
})
std_items <- cut_items(std_p, NULL)

# Angoff ratings that are the model's probabilities at given abilities
model_ratings <- function(thetas, labels = "Pass") {
  sheet <- rating_sheet(std_p, panelists = length(thetas), labels = c("Fail", labels))
  sheet$rating <- unlist(lapply(seq_along(thetas), function(i)
    rep(items_expected(std_items, thetas[i]), length(labels))))
  sheet
}

test_that("Angoff cuts are summed ratings, converted through the TCC", {
  r <- model_ratings(c(0.5, 0.5, 0.5))
  p <- suppressWarnings(set_standards(std_p, r, labels = c("Fail", "Pass")))
  st <- p$standards
  expect_equal(st$panel$raw, test_tcc(std_items, 0.5), tolerance = 1e-8)
  expect_equal(st$panel$theta, 0.5, tolerance = 1e-6)
  expect_equal(st$panel$sej_raw, 0)
  expect_equal(st$panelists$consistency, rep(1, 3), tolerance = 1e-8)
  expect_equal(p$cuts$scale, "raw")
  expect_equal(p$cuts$standards, "Angoff, round 1")
  expect_equal(sum(st$impact$share[st$impact$group == "All"]), 1)
  expect_equal(p$stages$status[p$stages$stage == "cuts"], "done")
  expect_match(p$code[length(p$code)], "set_standards")
  # the original Angoff method has one round
  expect_error(set_standards(p, r, labels = c("Fail", "Pass")), "one round")
})

test_that("the SEJ is the SD of panelists' (or tables') cuts over root n", {
  r <- model_ratings(c(-0.5, 0, 0.5, 1))
  p <- suppressWarnings(set_standards(std_p, r, method = "modified_angoff",
                                      labels = c("Fail", "Pass")))
  raws <- test_tcc(std_items, c(-0.5, 0, 0.5, 1))
  expect_equal(p$standards$panel$raw, mean(raws), tolerance = 1e-8)
  expect_equal(p$standards$panel$sej_raw, stats::sd(raws) / 2, tolerance = 1e-8)
  # tables are the units when given
  r$table <- rep(c("A", "A", "B", "B"), each = nrow(std_items))
  q <- suppressWarnings(set_standards(std_p, r, method = "modified_angoff",
                                      labels = c("Fail", "Pass")))
  tabs <- c(mean(raws[1:2]), mean(raws[3:4]))
  expect_equal(q$standards$panel$sej_raw, stats::sd(tabs) / sqrt(2), tolerance = 1e-8)
  # adjust moves the adopted cut by SEJs
  q <- suppressWarnings(set_standards(std_p, r, method = "modified_angoff", round = 1,
                                      labels = c("Fail", "Pass"), adjust = -1))
  expect_equal(q$standards$panel$adopted, mean(raws) - stats::sd(tabs) / sqrt(2),
               tolerance = 1e-8)
})

test_that("modified Angoff keeps rounds, feedback and reliability", {
  r1 <- model_ratings(c(-0.5, 0, 0.5, 1))
  p <- suppressWarnings(set_standards(std_p, r1, method = "modified_angoff",
                                      labels = c("Fail", "Pass")))
  r2 <- model_ratings(c(0.2, 0.3, 0.4, 0.5))
  p <- suppressWarnings(set_standards(p, r2, method = "modified_angoff"))
  st <- p$standards
  expect_equal(st$panel$round, 1:2)
  expect_true(st$panel$sd_theta[2] < st$panel$sd_theta[1])
  expect_equal(nrow(st$panelists), 8L)
  expect_equal(nrow(st$feedback), nrow(std_items))
  expect_false(is.unsorted(rev(st$feedback$sd_rating)))
  expect_true(all(c("model_at_cut", "observed", "gap") %in% names(st$feedback)))
  expect_equal(st$reliability$round, 1:2)
  expect_equal(p$cuts$standards, "Modified Angoff, round 2")
  # replacing a round
  p <- suppressWarnings(set_standards(p, r1, method = "modified_angoff", round = 2))
  expect_equal(p$standards$panel$theta[1], p$standards$panel$theta[2])
  # a Bookmark round starts a new study
  p <- suppressWarnings(set_standards(p, data.frame(panelist = 1:3, page = c(9, 10, 11)),
                                      method = "bookmark"))
  expect_equal(p$standards$panel$round, 1L)
})

test_that("angoff_icc() reproduces Shrout and Fleiss (1979)", {
  x <- rbind(c(9, 2, 5, 8), c(6, 1, 3, 2), c(8, 4, 6, 8), c(7, 1, 2, 6), c(10, 5, 6, 9),
             c(6, 2, 4, 7))
  d <- data.frame(panelist = rep(1:4, each = 6), item = rep(1:6, 4), rating = as.numeric(x),
                  cut = 1L)
  icc <- angoff_icc(d, NULL)
  expect_equal(round(icc$icc_single, 2), 0.29)
  expect_equal(round(icc$icc_panel, 2), 0.62)
})

test_that("ratings are checked and percentages are read", {
  r <- model_ratings(c(0, 0.4))
  r$rating <- round(100 * r$rating)
  p <- suppressWarnings(set_standards(std_p, r, labels = c("Fail", "Pass")))
  expect_equal(p$standards$panel$raw, sum(r$rating) / 200, tolerance = 1e-8)
  # a matrix of panelists by items
  m <- matrix(0.6, 3, nrow(std_items), dimnames = list(NULL, std_items$item))
  p <- suppressWarnings(set_standards(std_p, m))
  expect_equal(p$standards$panel$raw, 0.6 * nrow(std_items))
  bad <- model_ratings(0)
  expect_error(set_standards(std_p, bad[-1, ], labels = c("Fail", "Pass")), "all 20 items")
  bad$item[1] <- "Z99"
  expect_error(set_standards(std_p, bad, labels = c("Fail", "Pass")), "not on the test")
  yn <- model_ratings(0)
  expect_error(set_standards(std_p, yn, method = "yes_no", labels = c("Fail", "Pass")), "0 or 1")
  yn$rating <- as.numeric(yn$rating > 0.5)
  p <- suppressWarnings(set_standards(std_p, yn, method = "yes_no", labels = c("Fail", "Pass")))
  expect_equal(p$standards$panel$raw, sum(yn$rating))
  expect_error(set_standards(std_p, data.frame(panelist = 1, item = "I01")), "rating")
})

test_that("inconsistent panelists and wide panels are flagged", {
  r <- model_ratings(c(-1.5, 0, 1.5))
  rev_i <- r$panelist == 3
  r$rating[rev_i] <- 1 - r$rating[rev_i]
  p <- suppressWarnings(set_standards(std_p, r, labels = c("Fail", "Pass")))
  f <- flags(p, stage = "cuts")
  expect_true("panelist 3, cut 1 (Pass)" %in% f$target[f$check == "rater_consistency"])
  expect_true("cut 1 (Pass)" %in% f$target[f$check == "panel_agreement"])
  expect_true("cut 1 (Pass)" %in% f$target[f$check == "cut_sej"])
})

test_that("two cuts are adopted in order, and crossed panelists are flagged", {
  r <- model_ratings(c(-0.5, 0, 0.5), labels = c("Basic", "Proficient"))
  hi <- r$cut == "Proficient"
  r$rating[hi] <- unlist(lapply(c(1, 1.2, -1), function(t) items_expected(std_items, t)))
  p <- suppressWarnings(set_standards(std_p, r, labels = c("Below", "Basic", "Proficient")))
  expect_equal(nrow(p$cuts$table), 2L)
  f <- flags(p, stage = "cuts")
  expect_equal(f$target[f$check == "cut_order"], "panelist 3")
  r$rating[hi] <- 0.01
  expect_error(set_standards(std_p, r, labels = c("Below", "Basic", "Proficient")),
               "increasing order")
})

test_that("Bookmark cuts come from the ordered item booklet", {
  bm <- data.frame(panelist = 1:5, page = c(8, 10, 10, 11, 12))
  map <- item_map(std_p)
  p <- suppressWarnings(set_standards(std_p, bm, method = "bookmark"))
  expect_equal(p$standards$panelists$theta, map$theta[bm$page - 1])
  expect_equal(p$standards$panel$theta, stats::median(map$theta[bm$page - 1]))
  expect_equal(p$standards$panel$sej_theta,
               stats::sd(map$theta[bm$page - 1]) / sqrt(5) * sqrt(pi / 2))
  expect_equal(p$cuts$scale, "theta")
  q <- suppressWarnings(set_standards(std_p, bm, method = "bookmark", bookmark_cut = "at"))
  expect_equal(q$standards$panelists$theta, map$theta[bm$page])
  q <- suppressWarnings(set_standards(std_p, bm, method = "bookmark", bookmark_cut = "midpoint"))
  expect_equal(q$standards$panelists$theta, (map$theta[bm$page - 1] + map$theta[bm$page]) / 2)
  # a matrix of pages, panelists by cuts
  q <- suppressWarnings(set_standards(std_p, cbind(c(5, 6, 7), c(14, 15, 16)), method = "bookmark",
                                      labels = c("Low", "Mid", "High")))
  expect_equal(nrow(q$standards$panel), 2L)
  expect_error(set_standards(std_p, data.frame(panelist = 1, page = 1), method = "bookmark"),
               "outside the booklet")
  expect_error(set_standards(std_p, data.frame(panelist = 1, page = 22), method = "bookmark"),
               "outside the booklet")
  expect_s3_class(gg_standards(p), "ggplot")
  expect_s3_class(gg_standards(p, scale = "raw"), "ggplot")
})

test_that("the response probability can be adjusted for the format and guessing", {
  m50 <- item_map(std_p, rp = 0.5)
  it <- std_items[match(m50$item[1], std_items$item), ]
  expect_equal(item_probs(it$pars[[1]], it$itemtype, m50$theta[1])[1, 2], 0.5, tolerance = 1e-6,
               ignore_attr = TRUE)
  mg <- item_map(std_p, rp = 0.6, rp_rule = "guessing", guess = 0.25)
  expect_equal(unique(mg$rp), 0.25 + 0.75 * 0.6)
  # without a guessing parameter or `guess`, the rule changes nothing
  expect_equal(item_map(std_p, rp_rule = "guessing")$theta, item_map(std_p)$theta)
  expect_error(item_map(std_p, guess = 2), "chance level")
  bm <- data.frame(panelist = 1:3, page = c(9, 10, 11))
  p <- suppressWarnings(set_standards(std_p, bm, method = "bookmark", rp = 0.6,
                                      rp_rule = "guessing", guess = 0.25))
  expect_equal(p$standards$booklet$theta, mg$theta)
  expect_equal(p$standards$rp_rule, "guessing")
})

test_that("rating_sheet() makes forms, and recalibration clears the study", {
  s <- rating_sheet(std_p, panelists = c("Ana", "Ben"), labels = c("A", "B", "C"),
                    tables = c(1, 2))
  expect_equal(nrow(s), 2 * 2 * nrow(std_items))
  expect_true(all(is.na(s$rating)))
  expect_true("pass_rate" %in% names(s))
  b <- rating_sheet(std_p, panelists = 3, method = "bookmark")
  expect_equal(names(b), c("panelist", "cut", "page"))
  p <- suppressWarnings(set_standards(std_p, model_ratings(c(0, 0.2)), labels = c("Fail", "Pass")))
  f <- tempfile(fileext = ".html")
  p <- suppressWarnings(pipeline_report(p, file = f, open = FALSE, cards = FALSE))
  html <- paste(readLines(f, warn = FALSE), collapse = "\n")
  expect_match(html, "Standard setting")
  p <- suppressWarnings(calibrate(p, model = "2PL"))
  expect_null(p$standards)
})

test_that("beuk_compromise() finds where the Beuk line meets the pass-rate curve", {
  curve <- data.frame(score = 0:20, pass_rate = 1 - (0:20) / 20, source = "observed")
  pan <- data.frame(panelist = 1:3, cut = 1L, raw = c(9, 10, 11), pass_rate = c(0.6, 0.7, 0.8))
  b <- beuk_compromise(pan, curve, std_items, 1L)
  # line: 0.7 + (0.1 / 1) * (x - 10); curve: 1 - x / 20; they meet at x = 26 / 3.
  # The panel expected more passes (0.7) than the data give at its cut (0.5),
  # so the compromise lowers both the cut and the expected pass rate.
  expect_equal(b$beuk_raw, 26 / 3, tolerance = 1e-6)
  expect_equal(b$beuk_pass_rate, 1 - 26 / 60, tolerance = 1e-6)
  expect_equal(b$pass_rate_at_cut, 0.5)
  expect_equal(b$beuk_theta, tcc_inverse(std_items, 26 / 3), tolerance = 1e-6)
  # panelists who agree on the cut: The compromise is their cut
  pan$raw <- 10
  expect_equal(beuk_compromise(pan, curve, std_items, 1L)$beuk_raw, 10)
})

test_that("the Beuk compromise is a reality check on Angoff rounds", {
  r <- model_ratings(c(-0.5, 0, 0.5, 1))
  rates <- c("1" = 80, "2" = 75, "3" = 70, "4" = 60)
  p <- suppressWarnings(set_standards(std_p, r, method = "modified_angoff",
                                      labels = c("Fail", "Pass"), pass_rates = rates))
  b <- p$standards$beuk
  expect_equal(b$source, "observed")
  expect_equal(b$mean_pass_rate, 0.7125)
  expect_equal(b$mean_cut, p$standards$panel$raw, tolerance = 1e-8)
  curve <- p$standards$score_curve
  expect_equal(curve$pass_rate[1], 1)
  scores <- rowSums(std_p$data$responses)
  expect_equal(curve$pass_rate[curve$score == 10], mean(scores >= 10))
  line_at <- b$mean_pass_rate + b$sd_pass_rate / b$sd_cut * (b$beuk_raw - b$mean_cut)
  expect_equal(b$beuk_pass_rate, line_at, tolerance = 1e-6)
  expect_equal(p$standards$panelists$pass_rate, unname(rates) / 100)
  # the panel's cut is adopted unless the compromise is asked for
  expect_equal(p$cuts$table$raw, ceiling(p$standards$panel$raw))
  q <- suppressWarnings(set_standards(std_p, r, method = "modified_angoff",
                                      labels = c("Fail", "Pass"), pass_rates = rates,
                                      compromise = "beuk"))
  expect_equal(q$standards$panel$adopted, b$beuk_raw)
  expect_match(q$cuts$standards, "Beuk")
  expect_s3_class(gg_standards(q, type = "beuk"), "ggplot")
  # a pass_rate column on the rating sheet works too
  r$pass_rate <- NA
  r$pass_rate[match(names(rates), r$panelist)] <- rates
  q <- suppressWarnings(set_standards(std_p, r, method = "modified_angoff",
                                      labels = c("Fail", "Pass")))
  expect_equal(q$standards$beuk$beuk_raw, b$beuk_raw)
  # far-off expectations are flagged
  q <- suppressWarnings(set_standards(std_p, model_ratings(c(1.5, 1.7, 1.9)),
                                      labels = c("Fail", "Pass"),
                                      pass_rates = c("1" = 90, "2" = 85, "3" = 95)))
  f <- flags(q, stage = "cuts")
  expect_equal(f$target[f$check == "pass_rate_gap"], "cut 1 (Pass)")
  expect_error(set_standards(std_p, r[, names(r) != "pass_rate"], method = "modified_angoff",
                             labels = c("Fail", "Pass"), compromise = "beuk"), "pass rate")
  expect_error(set_standards(std_p, r, method = "modified_angoff", labels = c("Fail", "Pass"),
                             pass_rates = c("1" = 80)), "missing")
  expect_error(set_standards(std_p, data.frame(panelist = 1:2, page = c(9, 10)),
                             method = "bookmark", pass_rates = c("1" = 50, "2" = 60)), "Angoff")
})
