# Plots for the classical test theory functions.

ctt_seq_pal <- function(n) grDevices::colorRampPalette(c("#DCE9F5", "#8DB6DA", mv_colours[["primary"]], "#173A57"))(n)

#' Response distribution of each item
#'
#' One stacked bar per item showing the share of people choosing each
#' response option (or score).
#'
#' @param x a [ctt_describe()] object, a [ctt_data()] object or a data frame
#'   of item responses.
#' @return A ggplot object.
#' @examples
#' gg_responses(Science)
#' @export
gg_responses <- function(x) {
  if (!inherits(x, "ctt_describe")) x <- ctt_describe(x)
  f <- as.data.frame(x$freq)
  num <- suppressWarnings(as.numeric(f$response))
  lev <- if (!anyNA(num)) as.character(sort(unique(num))) else sort(unique(f$response))
  f$response <- factor(f$response, levels = lev)
  f$item <- factor(f$item, levels = rev(unique(f$item)))
  ggplot2::ggplot(f, ggplot2::aes(x = prop, y = item, fill = response)) +
    ggplot2::geom_col(width = 0.75, colour = "white", linewidth = 0.2,
                      position = ggplot2::position_stack(reverse = TRUE)) +
    ggplot2::scale_x_continuous(labels = function(v) paste0(round(100 * v), "%"), expand = c(0, 0)) +
    ggplot2::scale_fill_manual(values = ctt_seq_pal(length(lev))) +
    ggplot2::guides(fill = ggplot2::guide_legend(nrow = 1)) +
    ggplot2::labs(x = "Share of people", y = NULL, fill = "Response",
                  title = "How people answered each item") +
    theme_mirtverse()
}

#' Correlation heat map
#'
#' The lower triangle of an item correlation matrix: Blue for positive and red
#' for negative correlations, with the values printed in each cell.
#'
#' @param x a [ctt_cor()] object, a [ctt_data()] object or a data frame of
#'   item responses.
#' @param labels logical; print the correlations in the cells.
#' @return A ggplot object.
#' @examples
#' gg_cormat(Science)
#' @export
gg_cormat <- function(x, labels = TRUE) {
  if (!inherits(x, "ctt_cor")) x <- ctt_cor(x)
  m <- x$matrix
  idx <- which(lower.tri(m, diag = TRUE), arr.ind = TRUE)
  d <- data.frame(row = rownames(m)[idx[, 1]], col = colnames(m)[idx[, 2]], r = m[idx])
  d$row <- factor(d$row, levels = rev(rownames(m)))
  d$col <- factor(d$col, levels = colnames(m))
  size <- if (ncol(m) > 20) 2 else if (ncol(m) > 12) 2.6 else 3.2
  p <- ggplot2::ggplot(d, ggplot2::aes(col, row, fill = r)) +
    ggplot2::geom_tile(colour = "white", linewidth = 0.4) +
    ggplot2::scale_fill_gradient2(low = mv_colours[["accent"]], mid = "white",
                                  high = mv_colours[["primary"]], limits = c(-1, 1)) +
    ggplot2::coord_equal() +
    ggplot2::labs(x = NULL, y = NULL, fill = "r",
                  title = sprintf("%s correlations", cap(x$method)),
                  subtitle = if (nrow(x$negative)) "Red cells are negative: Check for reverse-worded items"
                             else "All correlations are positive") +
    theme_mirtverse() +
    ggplot2::theme(panel.grid = ggplot2::element_blank(),
                   axis.text.x = ggplot2::element_text(angle = 45, hjust = 1),
                   legend.position = "right")
  if (labels) p <- p + ggplot2::geom_text(ggplot2::aes(label = sub("^(-?)0\\.", "\\1.", sprintf("%.2f", r))),
                                          size = size, colour = ifelse(abs(d$r) > 0.6, "white", "grey20"))
  p
}

#' Difficulty and discrimination plot
#'
#' Items sorted from easiest to hardest, with a bar for difficulty and a bar
#' for discrimination (item-rest correlation or upper-lower index). The dashed
#' line marks the flag level from [ctt_items()].
#'
#' @param x a [ctt_items()] object, a [ctt_data()] object or a data frame of
#'   item responses.
#' @param discrim `"rir"` (item-rest correlation), `"rit"` (item-total) or
#'   `"uli"` (upper-lower index).
#' @return A ggplot object.
#' @examples
#' gg_dd(Science)
#' @export
gg_dd <- function(x, discrim = c("rir", "rit", "uli")) {
  discrim <- match.arg(discrim)
  if (!inherits(x, "ctt_items")) x <- ctt_items(x)
  t <- as.data.frame(x$table)
  t <- t[order(-t$difficulty), ]
  lab <- c(rir = "Discrimination (item-rest r)", rit = "Discrimination (item-total r)",
           uli = "Discrimination (upper-lower index)")[[discrim]]
  d <- rbind(data.frame(item = t$item, what = "Difficulty", value = t$difficulty),
             data.frame(item = t$item, what = lab, value = t[[discrim]]))
  d$item <- factor(d$item, levels = t$item)
  d$what <- factor(d$what, levels = c("Difficulty", lab))
  ggplot2::ggplot(d, ggplot2::aes(item, value, fill = what)) +
    ggplot2::geom_col(position = ggplot2::position_dodge(width = 0.75), width = 0.7) +
    ggplot2::geom_hline(yintercept = x$flag, linetype = "dashed", colour = mv_colours[["accent"]]) +
    ggplot2::scale_fill_manual(values = c("#8DB6DA", mv_colours[["primary"]])) +
    ggplot2::scale_y_continuous(limits = c(min(0, d$value, na.rm = TRUE), 1)) +
    ggplot2::labs(x = "Items, from easiest to hardest", y = NULL, fill = NULL,
                  title = "Difficulty and discrimination",
                  subtitle = sprintf("Dashed line: Flag level %s for discrimination", x$flag)) +
    theme_mirtverse() +
    ggplot2::theme(axis.text.x = ggplot2::element_text(angle = 45, hjust = 1))
}

#' Distractor analysis plot
#'
#' For a multiple-choice item, the share of each total-score group (lower,
#' middle, upper) choosing each option. The correct option should rise from
#' the lower to the upper group; good distractors fall.
#'
#' @param x a [ctt_items()] object computed from data with an answer key.
#' @param item the item to plot, by name. Defaults to the first item.
#' @return A ggplot object.
#' @examples
#' key <- c(1, 4, 5, 2, 3, 1, 2, 1, 3, 1, 2, 4, 2, 1, 5, 3, 4, 4, 1, 4, 3, 3, 4,
#'          1, 3, 5, 1, 3, 1, 5, 4, 5)
#' it <- ctt_items(ctt_data(SAT12, key = key, missing = 8))
#' gg_distractors(it, "Item.1")
#' @export
gg_distractors <- function(x, item = NULL) {
  if (!inherits(x, "ctt_items") || is.null(x$distractors))
    stop("`x` must come from ctt_items() on data with an answer key.", call. = FALSE)
  if (is.null(item)) item <- x$table$item[1]
  d <- as.data.frame(x$distractors[x$distractors$item == item, ])
  if (!nrow(d)) stop("Unknown item: ", item, call. = FALSE)
  d$option <- ifelse(d$correct, paste(d$option, "(key)"), d$option)
  d$role <- factor(ifelse(d$correct, "key", "distractor"), levels = c("distractor", "key"))
  ggplot2::ggplot(d, ggplot2::aes(group, prop, colour = option, group = option)) +
    ggplot2::geom_line(ggplot2::aes(linewidth = role)) + ggplot2::geom_point(size = 2.5) +
    ggplot2::scale_linewidth_manual(values = c(distractor = 0.6, key = 1.6), guide = "none") +
    ggplot2::scale_colour_manual(values = unname(c(mv_colours[c("primary", "accent", "good", "warn", "grey")],
                                                   grDevices::hcl.colors(6))[seq_along(unique(d$option))])) +
    ggplot2::scale_y_continuous(labels = function(v) paste0(round(100 * v), "%"), limits = c(0, 1)) +
    ggplot2::labs(x = "Total-score group", y = "Share choosing the option", colour = "Option",
                  title = sprintf("Distractor analysis: %s", item),
                  subtitle = "The key should rise from the lower to the upper group; distractors should fall") +
    theme_mirtverse()
}

#' Histogram of split-half reliabilities
#'
#' @param x a [split_half()] result with `type = "all"`, or data to pass to
#'   it.
#' @return A ggplot object.
#' @examples
#' gg_splits(Science)
#' @export
gg_splits <- function(x) {
  if (!inherits(x, "ctt_split")) x <- split_half(x, "all")
  if (x$type != "all") stop("Use split_half(x, type = \"all\") for this plot.", call. = FALSE)
  ggplot2::ggplot(data.frame(r = x$all), ggplot2::aes(r)) +
    ggplot2::geom_histogram(bins = 40, fill = "#8DB6DA", colour = "white") +
    ggplot2::geom_vline(xintercept = x$mean, colour = mv_colours[["accent"]], linewidth = 1,
                        linetype = "dashed") +
    ggplot2::labs(x = "Split-half reliability (Spearman-Brown corrected)", y = "Number of splits",
                  title = "Every way to split the test gives a different answer",
                  subtitle = sprintf("%d splits: Lowest %s, mean %s (dashed), highest %s",
                                     length(x$all), fmt(x$min, 2), fmt(x$mean, 2), fmt(x$max, 2))) +
    theme_mirtverse()
}

#' Spearman-Brown prophecy curve
#'
#' Predicted reliability as the test gets shorter or longer, with the current
#' test and an optional target marked.
#'
#' @param rel the current reliability.
#' @param items the current number of items.
#' @param target optional target reliability to mark.
#' @param max_items longest test to draw. Defaults to three times `items`.
#' @return A ggplot object.
#' @examples
#' gg_prophecy(0.87, items = 16, target = 0.90)
#' @export
gg_prophecy <- function(rel, items, target = NULL, max_items = 3 * items) {
  n <- seq(1, max(max_items, items + 1))
  d <- data.frame(items = n, reliability = spearman_brown_rel(rel, n / items))
  p <- ggplot2::ggplot(d, ggplot2::aes(items, reliability)) +
    ggplot2::geom_line(colour = mv_colours[["primary"]], linewidth = 1.1) +
    ggplot2::annotate("point", x = items, y = rel, size = 3.5, colour = mv_colours[["primary"]]) +
    ggplot2::annotate("text", x = items, y = rel, label = sprintf("Now: %d items, %s", items, fmt(rel)),
                      hjust = -0.1, vjust = 1.6, size = 3.5) +
    ggplot2::scale_y_continuous(limits = c(0, 1)) +
    ggplot2::labs(x = "Number of items", y = "Predicted reliability",
                  title = "Longer tests are more reliable, with diminishing returns") +
    theme_mirtverse()
  if (!is.null(target)) {
    need <- spearman_brown(rel, target = target, items = items)$items
    p <- p + ggplot2::geom_hline(yintercept = target, linetype = "dashed", colour = mv_colours[["accent"]]) +
      ggplot2::labs(subtitle = sprintf("Target %s needs about %d items", fmt(target), need))
  }
  p
}

#' Scale score against a criterion
#'
#' @param x a [ctt_validity()] object.
#' @param criterion the criterion to plot. Defaults to the first.
#' @param type `"scatter"` (score against the criterion, with a regression
#'   line) or `"ivi"` (item validity index of each item for the criterion).
#' @return A ggplot object.
#' @examples
#' set.seed(1)
#' d <- Science
#' d$criterion <- rowSums(Science) + rnorm(nrow(Science), 0, 3)
#' v <- ctt_validity(ctt_data(d, criteria = "criterion"))
#' gg_validity(v)
#' gg_validity(v, type = "ivi")
#' @export
gg_validity <- function(x, criterion = NULL, type = c("scatter", "ivi")) {
  if (!inherits(x, "ctt_validity")) stop("`x` must come from ctt_validity().", call. = FALSE)
  type <- match.arg(type)
  if (is.null(criterion)) criterion <- names(x$criteria)[1]
  if (!criterion %in% names(x$criteria)) stop("Unknown criterion: ", criterion, call. = FALSE)
  if (type == "ivi") {
    d <- as.data.frame(x$ivi[x$ivi$criterion == criterion, ])
    d$item <- factor(d$item, levels = d$item[order(d$ivi)])
    return(ggplot2::ggplot(d, ggplot2::aes(ivi, item)) +
      ggplot2::geom_col(fill = mv_colours[["primary"]], width = 0.7) +
      ggplot2::geom_vline(xintercept = 0, colour = "grey50") +
      ggplot2::labs(x = "Item validity index (SD x correlation with the criterion)", y = NULL,
                    title = sprintf("Which items carry the link to %s?", criterion)) +
      theme_mirtverse())
  }
  d <- data.frame(score = x$score, criterion = x$criteria[[criterion]])
  d <- d[stats::complete.cases(d), ]
  r <- x$table$r[x$table$criterion == criterion]
  ggplot2::ggplot(d, ggplot2::aes(score, criterion)) +
    ggplot2::geom_jitter(width = 0.2, height = 0, alpha = 0.35, colour = mv_colours[["primary"]]) +
    ggplot2::geom_smooth(method = "lm", formula = y ~ x, se = TRUE, colour = mv_colours[["accent"]]) +
    ggplot2::labs(x = sprintf("Scale score (%s)", x$score_type), y = criterion,
                  title = sprintf("Scale score and %s", criterion),
                  subtitle = sprintf("r = %s", fmt(r))) +
    theme_mirtverse()
}
