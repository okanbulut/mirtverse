nfc_x <- function() {
  ctt_data(nfc, items = sprintf("nfc%02d", 1:16), reverse = nfc_key,
           criteria = c("action_orientation", "effortful_control", "self_control"),
           groups = "sex")
}

sat_key <- c(1, 4, 5, 2, 3, 1, 2, 1, 3, 1, 2, 4, 2, 1, 5, 3, 4, 4, 1, 4, 3, 3, 4,
          1, 3, 5, 1, 3, 1, 5, 4, 5)

test_that("ctt_data picks items, reverses and scores with a key", {
  x <- nfc_x()
  expect_s3_class(x, "ctt_data")
  expect_equal(ncol(x$items), 16)
  expect_equal(x$type, "polytomous")
  expect_equal(x$items$nfc04, 8 - nfc$nfc04)
  expect_equal(x$items$nfc01, nfc$nfc01)
  expect_equal(x$reversed, names(nfc_key)[nfc_key == -1])
  # same result with item names
  y <- ctt_data(nfc, items = 5:20, reverse = names(nfc_key)[nfc_key == -1])
  expect_equal(y$items, x$items)
  # default items: whole numbers with few values, not criteria or groups
  z <- ctt_data(nfc[, -1], criteria = c("action_orientation", "effortful_control", "self_control"),
                groups = c("sex", "education"))
  expect_equal(names(z$items), c("age", sprintf("nfc%02d", 1:16))[-1])
  s <- ctt_data(SAT12, key = sat_key, missing = 8)
  expect_equal(s$type, "binary")
  expect_false(is.null(s$raw))
  expect_true(anyNA(s$items))
  expect_error(ctt_data(nfc, items = c("nfc01", "nope")), "not found")
  expect_error(ctt_data(SAT12, key = 1:3), "32 items")
})

test_that("descriptives match psych", {
  d <- ctt_describe(nfc_x())
  ref <- psych::describe(nfc_x()$items)
  expect_equal(d$items$mean, ref$mean)
  expect_equal(d$items$skew, ref$skew)
  expect_equal(nrow(d$criteria), 3)
  expect_equal(sum(d$freq$prop[d$freq$item == "nfc01"]), 1)
})

test_that("correlations: polychoric by default, negatives found before reversing", {
  r <- ctt_cor(nfc_x())
  expect_equal(r$method, "polychoric")
  expect_equal(nrow(r$negative), 0)
  raw <- ctt_cor(ctt_data(nfc, items = 5:20))
  expect_gt(nrow(raw$negative), 0)
  expect_true(all(raw$negative$r < 0))
  p <- ctt_cor(nfc_x(), "pearson")
  expect_equal(unname(p$matrix), unname(cor(nfc_x()$items)))
  expect_equal(ctt_cor(ctt_data(SAT12, key = sat_key, missing = 8))$method, "tetrachoric")
})

test_that("item analysis matches CTT and psych", {
  x <- nfc_x()
  it <- ctt_items(x)
  a <- psych::alpha(x$items, warnings = FALSE)
  expect_equal(it$alpha, a$total$raw_alpha, tolerance = 1e-6)
  expect_equal(it$table$rir, unname(a$item.stats$r.drop), tolerance = 1e-6)
  expect_equal(it$table$alpha_if_dropped, unname(a$alpha.drop$raw_alpha), tolerance = 1e-6)
  skip_if_not_installed("CTT")
  ref <- CTT::itemAnalysis(x$items)$itemReport
  expect_equal(it$table$rir, ref$pBis, tolerance = 1e-3)
  expect_equal(it$table$alpha_if_dropped, ref$alphaIfDeleted, tolerance = 1e-3)
})

test_that("binary item analysis gives p-values, ULI and distractors", {
  it <- ctt_items(ctt_data(SAT12, key = sat_key, missing = 8))
  expect_true(all(it$table$difficulty >= 0 & it$table$difficulty <= 1))
  expect_true(all(abs(it$table$uli) <= 1))
  expect_false(is.null(it$distractors))
  expect_setequal(levels(it$distractors$group), c("Lower", "Middle", "Upper"))
  expect_true(all(abs(tapply(it$distractors$prop, list(it$distractors$item, it$distractors$group), sum) - 1) < 1e-8))
})

test_that("reliability coefficients", {
  r <- ctt_reliability(nfc_x())
  a <- psych::alpha(nfc_x()$items, warnings = FALSE)$total$raw_alpha
  expect_equal(r$alpha, a, tolerance = 1e-8)
  expect_lt(r$table$lower[1], r$alpha)
  expect_gt(r$table$upper[1], r$alpha)
  expect_equal(r$sem, r$sd * sqrt(1 - r$alpha))
  # lambda 2 is never below alpha
  expect_gte(r$table$estimate[r$table$coefficient == "Guttman lambda 2"], r$alpha)
  b <- ctt_reliability(ctt_data(SAT12, key = sat_key, missing = 8))
  expect_true(all(c("KR-20", "KR-21") %in% b$table$coefficient))
  band <- score_band(r, 80)
  expect_equal(band$upper - band$lower, 2 * qnorm(0.975) * r$sem)
})

test_that("split-half and Spearman-Brown", {
  s <- split_half(nfc_x())
  expect_equal(round(s$r, 3), 0.807)    # the value on the EDPY 507 course page
  expect_equal(s$reliability, 2 * s$r / (1 + s$r))
  s2 <- split_half(nfc_x(), "random", seed = 2022)
  expect_equal(round(s2$r, 3), 0.826)
  all <- split_half(nfc_x(), "all", seed = 1)
  expect_true(all$min <= all$mean && all$mean <= all$max)
  expect_equal(round(spearman_brown(0.87, k = 0.5)$reliability, 2), 0.77)
  expect_equal(spearman_brown(0.87, target = 0.90, items = 16)$items, 22)
  skip_if_not_installed("CTT")
  expect_equal(spearman_brown(0.8, k = 2)$reliability,
               unname(CTT::spearman.brown(0.8, 2, "n")$r.new))
  expect_error(spearman_brown(0.8), "either")
})

test_that("criterion validity and correction for attenuation", {
  v <- ctt_validity(nfc_x(), rel_criteria = c(0.791, 0.817, 0.783))
  expect_equal(round(v$table$r, 2), c(0.28, 0.29, 0.26))
  expect_equal(v$table$corrected, v$table$r / sqrt(v$rel_scale * c(0.791, 0.817, 0.783)))
  iv <- v$ivi[v$ivi$criterion == "action_orientation", ]
  expect_equal(round(iv$ivi[iv$item == "nfc05"], 2), 0.06)
  expect_error(ctt_validity(ctt_data(Science)), "criterion")
  # unknown reliabilities stay NA; the others are still corrected
  v2 <- ctt_validity(nfc_x(), rel_criteria = c(NA, 0.817, NA))
  expect_equal(is.na(v2$table$corrected), c(TRUE, FALSE, TRUE))
  expect_equal(v2$table$corrected[2], v$table$corrected[2])
  expect_true(any(grepl("criterion, the correlation would be", unlist(interpret(v2)), fixed = TRUE)))
  expect_error(ctt_validity(nfc_x(), rel_criteria = c(1.2, NA, NA)), "at most 1")
})

test_that("Mantel-Haenszel matches difR", {
  set.seed(2)
  n <- 800
  grp <- rep(c("ref", "foc"), each = n / 2)
  theta <- rnorm(n)
  b <- seq(-1.5, 1.5, length.out = 12)
  bf <- b; bf[3] <- bf[3] + 1
  p <- sapply(1:12, function(j) plogis(theta - ifelse(grp == "foc", bf[j], b[j])))
  resp <- as.data.frame((matrix(runif(n * 12), n) < p) * 1)
  d <- ctt_dif(resp, group = grp, focal = "foc")
  expect_true(d$table$flag[3])
  expect_lt(d$table$delta[3], 0)
  skip_if_not_installed("difR")
  ref <- difR::difMH(resp, group = grp, focal.name = "foc", purify = FALSE)
  expect_equal(d$table$X2, unname(ref$MH), tolerance = 1e-6)
  expect_equal(d$table$alpha_mh, unname(ref$alphaMH), tolerance = 1e-6)
  lr <- ctt_dif(resp, group = grp, focal = "foc", method = "logistic")
  ref2 <- difR::difLogistic(resp, group = grp, focal.name = "foc", purify = FALSE)
  expect_equal(lr$table$X2, unname(ref2$Logistik), tolerance = 1e-4)
  expect_equal(lr$table$delta_r2, unname(ref2$deltaR2), tolerance = 1e-4)
})

test_that("logistic DIF works for ordered items and plots draw", {
  d <- ctt_dif(nfc_x(), method = "logistic")
  expect_equal(nrow(d$table), 16)
  expect_error(ctt_dif(nfc_x()), "0/1 items")
  expect_s3_class(gg_dif(d), "ggplot")
  expect_s3_class(gg_dif(d, type = "curves"), "ggplot")
  expect_s3_class(interpret(d), "mv_interpretation")
})

test_that("plots and interpretations", {
  x <- nfc_x()
  it <- ctt_items(x)
  expect_s3_class(gg_responses(x), "ggplot")
  expect_s3_class(gg_cormat(x), "ggplot")
  expect_s3_class(gg_dd(it), "ggplot")
  expect_s3_class(gg_splits(split_half(x, "all", seed = 1)), "ggplot")
  expect_s3_class(gg_prophecy(0.87, 16, target = 0.9), "ggplot")
  v <- ctt_validity(x)
  expect_s3_class(gg_validity(v), "ggplot")
  expect_s3_class(gg_validity(v, type = "ivi"), "ggplot")
  s <- ctt_items(ctt_data(SAT12, key = sat_key, missing = 8))
  expect_s3_class(gg_distractors(s, "Item.1"), "ggplot")
  for (obj in list(ctt_cor(x), it, ctt_reliability(x), split_half(x), v, s))
    expect_s3_class(interpret(obj), "mv_interpretation")
  expect_match(paste(unlist(interpret(ctt_cor(ctt_data(nfc, items = 5:20)))), collapse = " "), "Reverse-key")
})
