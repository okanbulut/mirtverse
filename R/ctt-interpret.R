# Plain-language interpretation of the classical test theory results.

rel_word <- function(r) {
  if (is.na(r)) return("not available")
  if (r >= 0.9) "excellent" else if (r >= 0.8) "good" else if (r >= 0.7) "acceptable"
  else if (r >= 0.6) "questionable" else "low"
}

#' @rdname interpret
#' @method interpret ctt_cor
#' @export
interpret.ctt_cor <- function(x, ...) {
  m <- x$matrix
  low <- m[lower.tri(m)]
  out <- c(sprintf("These are %s correlations between %d items. Their average is %s, and they range from %s to %s.",
                   x$method, ncol(m), fmt(mean(low)), fmt(min(low)), fmt(max(low))),
           if (x$method %in% c("polychoric", "tetrachoric"))
             sprintf("%s correlations estimate how strongly the traits behind the answers are related, so they are usually a little higher than Pearson correlations of the raw scores.",
                     cap(x$method)),
           if (x$smoothed) "The matrix was smoothed slightly so that it is positive definite; this is common with many items or sparse categories.")
  neg <- x$negative
  out2 <- if (nrow(neg)) {
    worst <- utils::head(neg, 5)
    c(sprintf("%d item pair%s correlate%s negatively, for example %s.", nrow(neg),
              if (nrow(neg) > 1) "s" else "", if (nrow(neg) > 1) "" else "s",
              paste(sprintf("%s and %s (%s)", worst$item1, worst$item2, fmt(worst$r)), collapse = "; ")),
      "Negative correlations usually mean that some items are worded in the opposite direction. Reverse-key those items before computing a total score.")
  } else "All correlations are positive, so the items point in the same direction."
  structure(list(Correlations = out, Direction = out2), class = "mv_interpretation")
}

#' @rdname interpret
#' @method interpret ctt_items
#' @export
interpret.ctt_items <- function(x, ...) {
  t <- as.data.frame(x$table)
  bin <- x$type == "binary"
  easy <- t$item[which.max(t$difficulty)]; hard <- t$item[which.min(t$difficulty)]
  diff_txt <- if (bin) {
    sprintf("Item difficulty is the proportion of people who answered correctly. It ranges from %s (%s, the hardest item) to %s (%s, the easiest).",
            fmt(min(t$difficulty)), hard, fmt(max(t$difficulty)), easy)
  } else {
    sprintf("For these rating-scale items, difficulty is the mean score on a 0 to 1 scale. Higher values mean people tend to agree more. It ranges from %s (%s) to %s (%s).",
            fmt(min(t$difficulty)), hard, fmt(max(t$difficulty)), easy)
  }
  f <- t[t$flag, ]
  best <- t$item[which.max(t$rir)]
  disc <- c(sprintf("The item-rest correlation asks: Do people who score high on the other items also score high on this one? Values range from %s to %s; %s discriminates best (%s).",
                    fmt(min(t$rir, na.rm = TRUE)), fmt(max(t$rir, na.rm = TRUE)), best, fmt(max(t$rir, na.rm = TRUE))),
            if (nrow(f)) sprintf("%d item%s fall%s below the flag level of %s: %s. Look at %s wording, scoring key and content before deciding to keep, revise or drop %s.",
                                 nrow(f), if (nrow(f) > 1) "s" else "", if (nrow(f) > 1) "" else "s",
                                 x$flag, paste(sprintf("%s (%s)", f$item, fmt(f$rir)), collapse = ", "),
                                 if (nrow(f) > 1) "their" else "its", if (nrow(f) > 1) "them" else "it")
            else sprintf("No item falls below the flag level of %s.", x$flag))
  up <- t[t$alpha_if_dropped > x$alpha + 0.005, ]
  alpha_txt <- c(sprintf("Coefficient alpha for all %d items is %s.", nrow(t), fmt(x$alpha)),
                 if (nrow(up)) sprintf("Dropping %s would raise alpha (to %s). A higher alpha alone is not a reason to drop an item: Check what the item adds to the content first.",
                                       paste(up$item, collapse = ", "), paste(fmt(up$alpha_if_dropped), collapse = ", "))
                 else "Dropping any single item would not raise alpha, so every item adds to the consistency of the total score.")
  out <- list(Difficulty = diff_txt, Discrimination = disc, `Alpha if dropped` = alpha_txt)
  if (!is.null(x$distractors)) {
    dd <- as.data.frame(x$distractors)
    lowg <- levels(dd$group)[1]; upg <- utils::tail(levels(dd$group), 1)
    lo <- dd[dd$group == lowg, ]; hi <- dd[dd$group == upg, ]
    m <- merge(lo, hi, by = c("item", "option", "correct"), suffixes = c(".lo", ".hi"))
    bad <- unique(m$item[!m$correct & m$prop.hi > m$prop.lo + 0.05])
    out$Distractors <- if (length(bad))
      sprintf("In %s, a wrong option attracts more of the upper group than of the lower group. That can mean the key is wrong or the option is partly correct; see gg_distractors().",
              paste(bad, collapse = ", "))
    else "Every wrong option attracts fewer people from the upper group than from the lower group, as good distractors should."
  }
  structure(out, class = "mv_interpretation")
}

#' @rdname interpret
#' @method interpret ctt_reliability
#' @export
interpret.ctt_reliability <- function(x, ...) {
  t <- as.data.frame(x$table)
  a <- t[1, ]
  om <- t$estimate[t$coefficient == "Omega total (one factor)"]
  out <- list(
    `Internal consistency` = c(
      sprintf("Coefficient alpha is %s (%d%% CI %s to %s), which is %s by common rules of thumb (.70 for research, .80 or more for decisions about individuals).",
              fmt(a$estimate), round(100 * x$conf), fmt(a$lower), fmt(a$upper), rel_word(a$estimate)),
      if (x$type == "binary") "For 0/1 items, alpha is the same as KR-20.",
      if (!is.na(om)) sprintf("Omega total, which allows items to differ in how strongly they reflect the trait, is %s.", fmt(om))),
    `Standard error of measurement` = c(
      sprintf("The total score has a standard deviation of %s, so the standard error of measurement is %s points: SD x sqrt(1 - alpha).",
              fmt(x$sd), fmt(x$sem)),
      sprintf("A person's observed score is likely (about 95%%) to lie within %s points of their true score.", fmt(1.96 * x$sem, 1))))
  structure(out, class = "mv_interpretation")
}

#' @rdname interpret
#' @method interpret ctt_split
#' @export
interpret.ctt_split <- function(x, ...) {
  if (x$type == "all") {
    out <- c(sprintf("Across %d ways of splitting the %d items, the corrected split-half reliability ranges from %s to %s, with a mean of %s.",
                     length(x$all), x$k, fmt(x$min), fmt(x$max), fmt(x$mean)),
             "That spread is why one split-half value depends on an arbitrary choice; coefficient alpha is close to the mean of all splits.")
  } else {
    out <- c(sprintf("The two halves (%s split) correlate %s. Each half is only half as long as the test, so the Spearman-Brown formula steps the correlation up to %s for the full test.",
                     x$type, fmt(x$r), fmt(x$reliability)),
             sprintf("This split-half reliability is %s.", rel_word(x$reliability)))
  }
  structure(list(`Split-half reliability` = out), class = "mv_interpretation")
}

#' @rdname interpret
#' @method interpret ctt_validity
#' @export
interpret.ctt_validity <- function(x, ...) {
  t <- as.data.frame(x$table)
  size <- function(r) { a <- abs(r); if (a >= 0.5) "large" else if (a >= 0.3) "medium" else if (a >= 0.1) "small" else "negligible" }
  obs <- vapply(seq_len(nrow(t)), function(i) sprintf("With %s, the correlation is %s (%d%% CI %s to %s, p %s), a %s effect by Cohen's guidelines.",
    t$criterion[i], fmt(t$r[i]), round(100 * x$conf), fmt(t$lower[i]), fmt(t$upper[i]),
    if (t$p.value[i] < .001) "< .001" else paste("=", fmt_p(t$p.value[i])), size(t$r[i])), character(1))
  out <- list(`Validity coefficients` = obs)
  tc <- t[!is.na(t$corrected), , drop = FALSE]
  if (nrow(tc))
    out$`Correction for attenuation` <- c(
      sprintf("Corrected for measurement error in both the scale and the %s, the %s %s.",
              if (nrow(tc) == 1) "criterion" else "criteria",
              if (nrow(tc) == 1) "correlation would be" else "correlations would be",
              paste(sprintf("%s with %s", fmt(tc$corrected), tc$criterion), collapse = ", ")),
      "The corrected values show how strongly the traits are related; the observed values show how well the scores predict in practice.")
  iv <- as.data.frame(x$ivi)
  low <- iv[order(iv$ivi), ][seq_len(min(2, nrow(iv))), ]
  out$`Item validity index` <- sprintf("Items with the lowest item validity index (%s) add least to the link with %s.",
                                       paste(sprintf("%s, %s", low$item, fmt(low$ivi)), collapse = "; "),
                                       iv$criterion[1])
  out$`Other evidence` <- "Criterion correlations are one source of validity evidence. Content, response processes, internal structure and the consequences of using the scores matter too."
  structure(out, class = "mv_interpretation")
}

#' @rdname interpret
#' @method interpret ctt_dif
#' @export
interpret.ctt_dif <- function(x, ...) {
  t <- as.data.frame(x$table)
  how <- if (x$method == "MH") "the Mantel-Haenszel test" else "logistic regression"
  out <- list(`DIF overview` = c(
    sprintf("Each item was checked with %s, comparing %s (reference, n = %d) with %s (focal, n = %d) at the same total score.",
            how, x$reference, x$n[["reference"]], x$focal, x$n[["focal"]]),
    "Matching on the total score separates DIF from impact: Groups may differ in overall ability, but people with the same score should answer an item the same way."))
  f <- t[t$flag, ]
  out$`DIF items` <- if (!nrow(f)) {
    sprintf("No item shows statistically significant DIF (%d tested).", nrow(t))
  } else if (x$method == "MH") {
    c(sprintf("%d of %d items show DIF: %s.", nrow(f), nrow(t), paste(sprintf(
        "%s (delta %s, class %s, %s)", f$item, fmt(f$delta), f$ets,
        ifelse(f$delta < 0, paste("harder for", x$focal), paste("easier for", x$focal))), collapse = "; ")),
      "Class A is negligible, B moderate and C large. Statistical DIF is not proof of bias: Ask content experts why the item might work differently before revising or removing it.")
  } else {
    nu <- f$item[f$p.nonuniform < x$alpha]
    c(sprintf("%d of %d items show DIF: %s.", nrow(f), nrow(t),
              paste(sprintf("%s (R-squared change %s, Zumbo-Thomas class %s, Jodoin-Gierl class %s)",
                            f$item, fmt(f$delta_r2, 3), f$zt, f$jg), collapse = "; ")),
      if (length(nu)) sprintf("For %s the group difference changes along the score scale (non-uniform DIF).", paste(nu, collapse = ", ")),
      "Statistical DIF is not proof of bias: Ask content experts why the item might work differently before revising or removing it.")
  }
  if (nrow(f)) {
    cls <- if (x$method == "MH") f$ets else f$zt
    if (all(cls == "A"))
      out$`DIF items` <- c(out$`DIF items`, "All flagged items are in class A: The differences are statistically significant but small. With large groups, even tiny differences reach significance, so judge DIF by its size as well as its p-value.")
  }
  structure(out, class = "mv_interpretation")
}
