# Differential item functioning from classical test theory: Mantel-Haenszel
# and logistic regression, matched on the observed total score.

#' DIF with Mantel-Haenszel and logistic regression
#'
#' Checks whether people from two groups with the same total score have the
#' same chance of answering an item correctly (or the same expected score).
#' Two classic methods, both matching people on the observed total score:
#'
#' * **Mantel-Haenszel** (`method = "MH"`, 0/1 items): A 2 x 2 table of group
#'   by correct/incorrect at each total score, combined into the common odds
#'   ratio `alpha_MH` and the chi-square test with continuity correction. The
#'   ETS delta is `-2.35 * log(alpha_MH)`; negative values mean the item is
#'   harder for the focal group. ETS classes: A (negligible) when |delta| < 1
#'   or the test is not significant, C (large) when |delta| >= 1.5 and the
#'   test is significant, B (moderate) otherwise. (The full ETS rule tests
#'   |delta| against 1 for class C; this simpler version is common in
#'   teaching.)
#' * **Logistic regression** (`method = "logistic"`, 0/1 or ordered items):
#'   Compares three models for the item, `score`, `score + group` and
#'   `score * group`. The two-degree-of-freedom likelihood-ratio test checks
#'   for any DIF; its two parts separate uniform DIF (the group term) from
#'   non-uniform DIF (the interaction). The effect size is the change in
#'   Nagelkerke R-squared, classified by Zumbo and Thomas (A < .13, B < .26,
#'   C otherwise) and by Jodoin and Gierl (A < .035, B < .07, C otherwise).
#'   Ordered items use a proportional-odds model ([MASS::polr()]).
#'
#' With `purify = TRUE`, items flagged in one round are left out of the
#' matching score of the other items in the next round, until the flags no
#' longer change.
#'
#' @param x a [ctt_data()] object with a group column, or a data frame of item
#'   responses (then give `group` as a vector).
#' @param group the group variable: The name of a group column in `x`, or a
#'   vector with one value per person. Defaults to the first group column.
#' @param focal the focal group. Defaults to the second group in sorted order;
#'   the other group is the reference group.
#' @param method `"MH"` or `"logistic"`.
#' @param purify logical; purify the matching score (see Details).
#' @param alpha significance level.
#' @param p_adjust p-value adjustment for multiple items, passed to
#'   [stats::p.adjust()] (`"none"`, `"holm"`, `"BH"`, ...).
#' @return An object of class `ctt_dif` with `table` (a tibble with one row
#'   per item; for MH: `item`, `alpha_mh`, `delta`, `X2`, `p.value`,
#'   `p.adjusted`, `ets`, `flag`; for logistic: `item`, `X2`, `p.value`,
#'   `p.adjusted`, `p.uniform`, `p.nonuniform`, `delta_r2`, `zt`, `jg`,
#'   `flag`), `method`, `reference`, `focal`, `alpha`, `purified` and the
#'   data used.
#' @examples
#' set.seed(2)
#' n <- 600
#' grp <- rep(c("ref", "foc"), each = n / 2)
#' theta <- rnorm(n)
#' b <- seq(-1.5, 1.5, length.out = 12)
#' b_foc <- b; b_foc[3] <- b_foc[3] + 1          # item 3 harder for the focal group
#' p <- sapply(1:12, function(j) plogis(theta - ifelse(grp == "foc", b_foc[j], b[j])))
#' resp <- as.data.frame((matrix(runif(n * 12), n) < p) * 1)
#' ctt_dif(resp, group = grp, focal = "foc")
#' @export
ctt_dif <- function(x, group = NULL, focal = NULL, method = c("MH", "logistic"),
                    purify = FALSE, alpha = 0.05, p_adjust = "none") {
  method <- match.arg(method)
  g <- NULL
  if (inherits(x, "ctt_data")) {
    if (is.null(group)) {
      if (!ncol(x$groups)) stop("No group column: Give `group` or set ctt_data(groups = ).",
                                call. = FALSE)
      g <- x$groups[[1]]; gname <- names(x$groups)[1]
    } else if (is.character(group) && length(group) == 1 && group %in% names(x$groups)) {
      g <- x$groups[[group]]; gname <- group
    }
  } else {
    x <- ctt_data(x)
  }
  if (is.null(g)) {
    if (length(group) != x$n) stop("`group` must name a group column or have one value per person.",
                                   call. = FALSE)
    g <- group; gname <- "group"
  }
  g <- as.character(g)
  lev <- sort(unique(stats::na.omit(g)))
  if (length(lev) != 2) stop(sprintf("DIF needs exactly two groups; `%s` has %d.", gname, length(lev)),
                             call. = FALSE)
  if (is.null(focal)) focal <- lev[2]
  if (!focal %in% lev) stop("`focal` must be one of: ", paste(lev, collapse = ", "), call. = FALSE)
  reference <- setdiff(lev, focal)
  if (method == "MH" && x$type != "binary")
    stop("Mantel-Haenszel needs 0/1 items; use method = \"logistic\" for ordered items.", call. = FALSE)
  ok <- stats::complete.cases(x$items) & !is.na(g)
  d <- as.matrix(x$items[ok, , drop = FALSE])
  foc <- g[ok] == focal
  items <- colnames(d)
  anchors <- rep(TRUE, length(items))
  run <- function(anchors) {
    rows <- lapply(seq_along(items), function(j) {
      score <- rowSums(d[, anchors & seq_along(items) != j, drop = FALSE]) + d[, j]
      if (method == "MH") dif_mh(d[, j], foc, score) else dif_lr(d[, j], foc, score, x$type)
    })
    tab <- tibble::as_tibble(do.call(rbind, rows))
    tab <- tibble::add_column(tab, item = items, .before = 1)
    tab$p.adjusted <- stats::p.adjust(tab$p.value, method = p_adjust)
    tab$flag <- !is.na(tab$p.adjusted) & tab$p.adjusted < alpha
    if (method == "MH") {
      tab$ets <- ifelse(!tab$flag | abs(tab$delta) < 1, "A", ifelse(abs(tab$delta) >= 1.5, "C", "B"))
    }
    tab
  }
  tab <- run(anchors)
  rounds <- 1L
  if (purify) {
    repeat {
      new <- !tab$flag
      if (identical(new, anchors) || rounds >= 10L || sum(new) < 2) break
      anchors <- new
      tab <- run(anchors)
      rounds <- rounds + 1L
    }
  }
  cols <- if (method == "MH") c("item", "alpha_mh", "delta", "X2", "p.value", "p.adjusted", "ets", "flag")
          else c("item", "X2", "p.value", "p.adjusted", "p.uniform", "p.nonuniform", "delta_r2", "zt", "jg", "flag")
  structure(list(table = tab[cols], method = method, reference = reference, focal = focal,
                 group_name = gname, alpha = alpha, p_adjust = p_adjust, purified = purify,
                 rounds = rounds, n = c(reference = sum(!foc), focal = sum(foc)),
                 items = d, focal_vec = foc, type = x$type),
            class = "ctt_dif")
}

dif_mh <- function(y, foc, score) {
  num <- den <- a_sum <- e_sum <- v_sum <- 0
  for (s in unique(score)) {
    k <- score == s
    tt <- sum(k)
    if (tt < 2) next
    a <- sum(y[k] == 1 & !foc[k]); b <- sum(y[k] == 0 & !foc[k])
    cc <- sum(y[k] == 1 & foc[k]); dd <- sum(y[k] == 0 & foc[k])
    nr <- a + b; nf <- cc + dd; m1 <- a + cc; m0 <- b + dd
    if (nr == 0 || nf == 0) next
    num <- num + a * dd / tt; den <- den + b * cc / tt
    a_sum <- a_sum + a; e_sum <- e_sum + nr * m1 / tt
    v_sum <- v_sum + nr * nf * m1 * m0 / (tt^2 * (tt - 1))
  }
  a_mh <- if (den > 0) num / den else NA_real_
  x2 <- if (v_sum > 0) (abs(a_sum - e_sum) - 0.5)^2 / v_sum else NA_real_
  data.frame(alpha_mh = a_mh, delta = -2.35 * log(a_mh), X2 = x2,
             p.value = stats::pchisq(x2, 1, lower.tail = FALSE))
}

dif_lr <- function(y, foc, score, type) {
  grp <- factor(ifelse(foc, "focal", "reference"), levels = c("reference", "focal"))
  n <- length(y)
  score <- score - mean(score)   # centring helps polr converge and leaves the tests unchanged
  if (type == "binary") {
    fit <- function(f) stats::glm(f, family = stats::binomial())
    m00 <- fit(y ~ 1); m0 <- fit(y ~ score); m1 <- fit(y ~ score + grp); m2 <- fit(y ~ score * grp)
  } else {
    yy <- factor(y, ordered = TRUE)
    fit <- function(f) tryCatch(suppressWarnings(MASS::polr(f, Hess = FALSE, method = "logistic")),
                                error = function(e) NULL)
    m00 <- fit(yy ~ 1); m0 <- fit(yy ~ score); m1 <- fit(yy ~ score + grp); m2 <- fit(yy ~ score * grp)
    if (any(vapply(list(m00, m0, m1, m2), is.null, logical(1))))
      return(data.frame(X2 = NA_real_, p.value = NA_real_, p.uniform = NA_real_,
                        p.nonuniform = NA_real_, delta_r2 = NA_real_, zt = NA_character_,
                        jg = NA_character_))
  }
  ll <- function(m) as.numeric(stats::logLik(m))
  r2n <- function(m) (1 - exp(2 * (ll(m00) - ll(m)) / n)) / (1 - exp(2 * ll(m00) / n))
  x2 <- 2 * (ll(m2) - ll(m0))
  dr2 <- r2n(m2) - r2n(m0)
  data.frame(X2 = x2, p.value = stats::pchisq(x2, 2, lower.tail = FALSE),
             p.uniform = stats::pchisq(2 * (ll(m1) - ll(m0)), 1, lower.tail = FALSE),
             p.nonuniform = stats::pchisq(2 * (ll(m2) - ll(m1)), 1, lower.tail = FALSE),
             delta_r2 = dr2,
             zt = if (dr2 < 0.13) "A" else if (dr2 < 0.26) "B" else "C",
             jg = if (dr2 < 0.035) "A" else if (dr2 < 0.07) "B" else "C")
}

#' @method print ctt_dif
#' @export
print.ctt_dif <- function(x, ...) {
  cat(sprintf("DIF (%s): %s (reference, n = %d) vs %s (focal, n = %d), %d items\n",
              if (x$method == "MH") "Mantel-Haenszel" else "logistic regression",
              x$reference, x$n[["reference"]], x$focal, x$n[["focal"]], nrow(x$table)))
  cat(sprintf("Matched on the total score%s; %sp < %s flags DIF\n\n",
              if (x$purified) sprintf(" (purified, %d rounds)", x$rounds) else "",
              if (x$p_adjust == "none") "" else paste0(x$p_adjust, "-adjusted "), x$alpha))
  show <- as.data.frame(x$table)
  num <- intersect(c("alpha_mh", "delta", "X2", "delta_r2"), names(show))
  show[num] <- lapply(show[num], function(v) round(v, 3))
  for (p in intersect(c("p.value", "p.adjusted", "p.uniform", "p.nonuniform"), names(show)))
    show[[p]] <- fmt_p(show[[p]])
  show$flag <- ifelse(x$table$flag, "DIF", "")
  print(show, row.names = FALSE)
  invisible(x)
}

#' @method tidy ctt_dif
#' @export
tidy.ctt_dif <- function(x, ...) x$table

gg_ctt_dif <- function(x, type = c("effect", "curves"), which.items = NULL, bins = 5) {
  type <- match.arg(type)
  tab <- as.data.frame(x$table)
  if (type == "effect") {
    tab <- tab[!is.na(tab$X2), , drop = FALSE]   # items where the model could not be fitted
    if (x$method == "MH") {
      tab$value <- tab$delta
      cls <- tab$ets
      xlab <- sprintf("ETS delta (negative: harder for %s)", x$focal)
      bands <- c(-1.5, -1, 1, 1.5)
      sub <- "Dashed lines at |delta| = 1 and 1.5 separate ETS classes A, B and C"
    } else {
      tab$value <- tab$delta_r2
      cls <- tab$zt
      xlab <- "Change in Nagelkerke R-squared"
      bands <- c(0.035, 0.07, 0.13)
      sub <- "Dashed lines at .035 and .07 (Jodoin-Gierl) and .13 (Zumbo-Thomas)"
    }
    tab$class <- factor(ifelse(tab$flag, paste("DIF, class", cls), "No DIF"))
    tab$item <- factor(tab$item, levels = rev(tab$item))
    pal <- c("No DIF" = mv_colours[["primary"]], "DIF, class A" = "#E9C46A",
             "DIF, class B" = mv_colours[["warn"]], "DIF, class C" = mv_colours[["accent"]])
    return(ggplot2::ggplot(tab, ggplot2::aes(x = value, y = item, colour = class)) +
      ggplot2::geom_vline(xintercept = 0, colour = "grey50") +
      ggplot2::geom_vline(xintercept = bands, colour = "grey70", linetype = "dashed") +
      ggplot2::geom_segment(ggplot2::aes(x = 0, xend = value, yend = item), colour = "grey80") +
      ggplot2::geom_point(size = 3) +
      ggplot2::scale_colour_manual(values = pal, drop = TRUE) +
      ggplot2::labs(x = xlab, y = NULL, colour = NULL, title = "Differential item functioning",
                    subtitle = sub) +
      theme_mirtverse())
  }
  if (is.null(which.items)) {
    which.items <- tab$item[tab$flag]
    if (!length(which.items)) which.items <- tab$item[which.max(tab$X2)]
  }
  bad <- setdiff(which.items, tab$item)
  if (length(bad)) stop("Unknown item(s): ", paste(bad, collapse = ", "), call. = FALSE)
  d <- x$items
  tot <- rowSums(d)
  brk <- unique(stats::quantile(tot, seq(0, 1, length.out = bins + 1), type = 1))
  bin <- cut(tot, brk, include.lowest = TRUE)
  grp <- ifelse(x$focal_vec, x$focal, x$reference)
  out <- do.call(rbind, lapply(which.items, function(it) {
    a <- stats::aggregate(list(score = d[, it]), list(bin = bin, group = grp), mean)
    m <- stats::aggregate(list(total = tot), list(bin = bin, group = grp), mean)
    cbind(item = it, merge(a, m))
  }))
  out$item <- factor(out$item, levels = which.items)
  out$group <- factor(out$group, levels = c(x$reference, x$focal))
  ggplot2::ggplot(out, ggplot2::aes(total, score, colour = group)) +
    ggplot2::geom_line(linewidth = 0.9) + ggplot2::geom_point(size = 2) +
    ggplot2::facet_wrap(~item) +
    ggplot2::scale_colour_manual(values = unname(mv_colours[c("primary", "accent")])) +
    ggplot2::labs(x = "Mean total score in the score group",
                  y = if (x$type == "binary") "Proportion correct" else "Mean item score",
                  colour = NULL, title = "Item scores by group at the same total score",
                  subtitle = "Lines that separate point to DIF; lines that cross point to non-uniform DIF") +
    theme_mirtverse()
}
