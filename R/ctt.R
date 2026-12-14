# Classical test theory (CTT): data, descriptives, correlations, item
# analysis, reliability, split-half, Spearman-Brown and validity.

#' Prepare data for a classical test theory analysis
#'
#' Collects everything the other `ctt_*()` functions need in one object: The
#' item responses (scored with an answer key and reverse-keyed where needed),
#' and optional criterion and group variables. Every `ctt_*()` function also
#' accepts a plain data frame of item responses and calls `ctt_data()` on it.
#'
#' @param data a data frame with one row per person.
#' @param items the item columns, as names or positions. Defaults to every
#'   column that is not named in `criteria`, `groups` or `id` and that looks
#'   like an item (whole numbers with at most 10 distinct values).
#' @param key optional answer key for multiple-choice items: One correct
#'   option per item. The items are then scored 0/1 and the raw answers are
#'   kept for distractor analysis.
#' @param reverse optional reverse-keyed items: Item names, or a vector of 1
#'   and -1 with one value per item (as in [psych::reverse.code()]). A
#'   reversed item is scored `min + max - x`.
#' @param min,max the lowest and highest possible item score, used for
#'   reverse-keying and for the difficulty of polytomous items. Default to the
#'   lowest and highest score observed across the items.
#' @param criteria optional criterion columns for [ctt_validity()].
#' @param groups optional group columns for [ctt_dif()] and group plots.
#' @param id optional id column, kept out of the analysis.
#' @param missing optional codes that mean "missing" (for example `9` or
#'   `c(98, 99)`); they become `NA` in the item columns.
#' @return An object of class `ctt_data`: A list with `items` (the scored item
#'   responses), `raw` (the unscored answers, when `key` is given), `key`,
#'   `reversed` (names of reversed items), `criteria`, `groups`, `type`
#'   (`"binary"` or `"polytomous"`), `min` and `max`.
#' @examples
#' x <- ctt_data(Science)
#' x
#' @export
ctt_data <- function(data, items = NULL, key = NULL, reverse = NULL, min = NULL, max = NULL,
                     criteria = NULL, groups = NULL, id = NULL, missing = NULL) {
  if (inherits(data, "ctt_data")) return(data)
  if (is.matrix(data)) data <- as.data.frame(data)
  if (!is.data.frame(data)) stop("`data` must be a data frame.", call. = FALSE)
  data <- as.data.frame(data)
  pick <- function(v, what) {
    if (is.null(v)) return(character())
    if (is.numeric(v)) v <- names(data)[v]
    bad <- setdiff(v, names(data))
    if (length(bad)) stop(sprintf("%s not found in the data: %s", what, paste(bad, collapse = ", ")),
                          call. = FALSE)
    v
  }
  criteria <- pick(criteria, "Criterion column(s)")
  groups <- pick(groups, "Group column(s)")
  id <- pick(id, "Id column")
  if (is.null(items)) {
    rest <- setdiff(names(data), c(criteria, groups, id))
    looks <- vapply(rest, function(nm) {
      v <- data[[nm]]
      if (!is.null(missing)) v[v %in% missing] <- NA
      v <- v[!is.na(v)]
      is.numeric(v) && length(v) > 0 && all(v == round(v)) && length(unique(v)) <= 10
    }, logical(1))
    if (!is.null(key)) looks[] <- TRUE
    items <- rest[looks]
    if (!length(items)) stop("No item columns found; name them with `items`.", call. = FALSE)
  } else {
    items <- pick(items, "Item column(s)")
  }
  if (length(items) < 2) stop("A CTT analysis needs at least two items.", call. = FALSE)
  resp <- data[, items, drop = FALSE]
  if (!is.null(missing)) resp[] <- lapply(resp, function(v) { v[v %in% missing] <- NA; v })
  raw <- NULL
  if (!is.null(key)) {
    if (length(key) != length(items))
      stop(sprintf("`key` has %d entries but there are %d items.", length(key), length(items)),
           call. = FALSE)
    raw <- resp
    resp <- as.data.frame(mirt::key2binary(as.matrix(resp), key))
    resp[is.na(as.matrix(raw))] <- NA
    names(resp) <- items
  }
  num <- vapply(resp, is.numeric, logical(1))
  if (!all(num)) stop("Item columns must be numeric: ", paste(items[!num], collapse = ", "),
                      ". Give an answer key to score letter answers.", call. = FALSE)
  if (is.null(min)) min <- suppressWarnings(min(as.matrix(resp), na.rm = TRUE))
  if (is.null(max)) max <- suppressWarnings(max(as.matrix(resp), na.rm = TRUE))
  reversed <- character()
  if (!is.null(reverse)) {
    if (is.numeric(reverse) && length(reverse) == length(items) && all(reverse %in% c(-1, 1))) {
      reversed <- items[reverse == -1]
    } else {
      reversed <- pick(if (is.numeric(reverse)) items[reverse] else reverse, "Reverse-keyed item(s)")
      bad <- setdiff(reversed, items)
      if (length(bad)) stop("Reverse-keyed items must be item columns: ", paste(bad, collapse = ", "),
                            call. = FALSE)
    }
    for (nm in reversed) resp[[nm]] <- min + max - resp[[nm]]
  }
  vals <- unique(stats::na.omit(unlist(resp, use.names = FALSE)))
  type <- if (all(vals %in% c(0, 1))) "binary" else "polytomous"
  structure(list(items = resp, raw = raw, key = key, reversed = reversed,
                 criteria = data[, criteria, drop = FALSE], groups = data[, groups, drop = FALSE],
                 type = type, min = min, max = max, n = nrow(data)),
            class = "ctt_data")
}

#' @method print ctt_data
#' @export
print.ctt_data <- function(x, ...) {
  cat(sprintf("CTT data: %d people, %d %s items (scores %s to %s)\n", x$n, ncol(x$items),
              x$type, x$min, x$max))
  miss <- mean(is.na(x$items))
  cat(sprintf("Missing item responses: %s%%\n", fmt(100 * miss, 1)))
  if (!is.null(x$key)) cat("Scored with an answer key; raw answers kept for distractor analysis\n")
  if (length(x$reversed)) cat("Reverse-keyed:", paste(x$reversed, collapse = ", "), "\n")
  if (ncol(x$criteria)) cat("Criteria:", paste(names(x$criteria), collapse = ", "), "\n")
  if (ncol(x$groups)) cat("Groups:", paste(names(x$groups), collapse = ", "), "\n")
  invisible(x)
}

as_ctt <- function(x) if (inherits(x, "ctt_data")) x else ctt_data(x)

ctt_total <- function(x) rowSums(x$items)

#' Descriptive statistics for items and other variables
#'
#' Means, standard deviations, ranges, skewness and kurtosis for every item
#' and every criterion variable, and the share of people choosing each
#' response option of each item.
#'
#' @param x a [ctt_data()] object or a data frame of item responses.
#' @return An object of class `ctt_describe` with `items` and `criteria`
#'   (tibbles from [psych::describe()] plus the share missing) and `freq` (a
#'   long tibble: `item`, `response`, `n`, `prop`).
#' @examples
#' ctt_describe(Science)
#' @export
ctt_describe <- function(x) {
  x <- as_ctt(x)
  desc <- function(df) {
    if (!ncol(df)) return(NULL)
    d <- suppressWarnings(psych::describe(df))
    tibble::tibble(variable = rownames(d), n = d$n, missing = nrow(df) - d$n,
                   mean = d$mean, sd = d$sd, median = d$median, min = d$min, max = d$max,
                   skew = d$skew, kurtosis = d$kurtosis)
  }
  freq <- do.call(rbind, lapply(names(x$items), function(nm) {
    src <- if (!is.null(x$raw)) x$raw[[nm]] else x$items[[nm]]
    tab <- table(src, useNA = "no")
    data.frame(item = nm, response = names(tab), n = as.integer(tab),
               prop = as.numeric(tab) / sum(tab), stringsAsFactors = FALSE)
  }))
  num_crit <- x$criteria[vapply(x$criteria, is.numeric, logical(1))]
  structure(list(items = desc(x$items), criteria = desc(num_crit),
                 freq = tibble::as_tibble(freq), data = x),
            class = "ctt_describe")
}

#' @method print ctt_describe
#' @export
print.ctt_describe <- function(x, ...) {
  show <- function(d) {
    d <- as.data.frame(d)
    num <- vapply(d, is.numeric, logical(1))
    d[num] <- lapply(d[num], function(v) round(v, 2))
    print(d, row.names = FALSE)
  }
  cat("Items\n"); show(x$items)
  if (!is.null(x$criteria)) { cat("\nOther variables\n"); show(x$criteria) }
  invisible(x)
}

#' @method tidy ctt_describe
#' @export
tidy.ctt_describe <- function(x, ...) x$items

#' Correlations between items
#'
#' Pearson correlations treat item scores as interval data. Tetrachoric (for
#' 0/1 items) and polychoric (for ordered categories) correlations estimate
#' the correlation between the continuous traits assumed to lie behind the
#' answers, which is usually higher and a better input for factor analysis.
#'
#' @param x a [ctt_data()] object or a data frame of item responses.
#' @param method `"auto"` (tetrachoric for 0/1 items, polychoric for up to 10
#'   ordered categories, Pearson otherwise), `"pearson"`, `"spearman"`,
#'   `"polychoric"` or `"tetrachoric"`.
#' @return An object of class `ctt_cor`: A list with `matrix` (the correlation
#'   matrix), `method`, `smoothed` (`TRUE` when the matrix had to be smoothed
#'   to be positive definite) and `negative` (a tibble of item pairs with a
#'   negative correlation, a sign of reverse-worded items).
#' @examples
#' ctt_cor(Science)
#' @export
ctt_cor <- function(x, method = c("auto", "pearson", "spearman", "polychoric", "tetrachoric")) {
  x <- as_ctt(x)
  method <- match.arg(method)
  d <- x$items
  if (method == "auto") {
    ncat <- max(vapply(d, function(v) length(unique(stats::na.omit(v))), integer(1)))
    method <- if (x$type == "binary") "tetrachoric" else if (ncat <= 10) "polychoric" else "pearson"
  }
  smoothed <- FALSE
  m <- switch(method,
    pearson = stats::cor(d, use = "pairwise.complete.obs"),
    spearman = stats::cor(d, use = "pairwise.complete.obs", method = "spearman"),
    polychoric = , tetrachoric = {
      warn <- character()
      fit <- withCallingHandlers(
        tryCatch(quiet_psych(if (method == "polychoric") psych::polychoric(d, smooth = TRUE)
                             else psych::tetrachoric(d, smooth = TRUE)),
                 error = function(e) NULL),
        warning = function(w) { warn <<- c(warn, conditionMessage(w)); invokeRestart("muffleWarning") })
      if (is.null(fit)) {
        warning(sprintf("The %s correlations could not be computed; using Pearson instead.", method),
                call. = FALSE)
        method <- "pearson"
        stats::cor(d, use = "pairwise.complete.obs")
      } else {
        smoothed <- any(grepl("smooth", warn, ignore.case = TRUE))
        fit$rho
      }
    })
  dimnames(m) <- list(names(d), names(d))
  idx <- which(lower.tri(m) & m < 0, arr.ind = TRUE)
  neg <- tibble::tibble(item1 = rownames(m)[idx[, 2]], item2 = colnames(m)[idx[, 1]],
                        r = m[idx])
  neg <- neg[order(neg$r), ]
  structure(list(matrix = m, method = method, smoothed = smoothed, negative = neg,
                 n = nrow(d)), class = "ctt_cor")
}

#' @method print ctt_cor
#' @export
print.ctt_cor <- function(x, ...) {
  cat(sprintf("%s correlations between %d items%s\n\n", cap(x$method), ncol(x$matrix),
              if (x$smoothed) " (smoothed to be positive definite)" else ""))
  print(round(x$matrix, 2))
  if (nrow(x$negative))
    cat(sprintf("\n%d negative correlation%s: Check for reverse-worded items.\n", nrow(x$negative),
                if (nrow(x$negative) > 1) "s" else ""))
  invisible(x)
}

#' @method tidy ctt_cor
#' @export
tidy.ctt_cor <- function(x, ...) {
  m <- x$matrix
  idx <- which(lower.tri(m), arr.ind = TRUE)
  tibble::tibble(item1 = rownames(m)[idx[, 2]], item2 = colnames(m)[idx[, 1]], r = m[idx])
}

quiet_psych <- function(expr) {
  out <- NULL
  utils::capture.output(out <- suppressMessages(expr))
  out
}

cap <- function(s) paste0(toupper(substring(s, 1, 1)), substring(s, 2))

#' Classical item analysis
#'
#' For every item: Its difficulty, its discrimination (item-total and
#' item-rest correlations, and the upper-lower index), and coefficient alpha
#' with the item dropped. With an answer key, also the distractor analysis:
#' The share of each score group choosing each option.
#'
#' Difficulty is the proportion correct for 0/1 items and the mean score on a
#' 0 to 1 scale, `(mean - min) / (max - min)`, for polytomous items. The
#' upper-lower index (ULI) is the difference in that difficulty between the
#' top and bottom `prop` of people by total score. The item-rest correlation
#' (RIR) correlates the item with the total of the other items, so the item
#' is not correlated with itself.
#'
#' @param x a [ctt_data()] object or a data frame of item responses.
#' @param flag items whose item-rest correlation is below this value are
#'   flagged. Many authors use 0.20.
#' @param prop share of people in the upper and lower groups for the ULI;
#'   0.27 is the classical choice.
#' @param groups number of total-score groups for the distractor analysis.
#' @return An object of class `ctt_items` with `table` (a tibble: `item`, `n`,
#'   `mean`, `sd`, `difficulty`, `rit`, `rir`, `uli`, `alpha_if_dropped`,
#'   `flag`), `distractors` (a tibble, or `NULL` without a key), `alpha` and
#'   `flag`.
#' @examples
#' ctt_items(Science)
#' @export
ctt_items <- function(x, flag = 0.20, prop = 0.27, groups = 3) {
  x <- as_ctt(x)
  d <- x$items
  k <- ncol(d)
  cc <- d[stats::complete.cases(d), , drop = FALSE]
  tot <- rowSums(cc)
  rng <- if (x$max > x$min) x$max - x$min else 1
  diffc <- function(v) (mean(v) - x$min) / rng
  lo <- tot <= stats::quantile(tot, prop, type = 1)
  hi <- tot >= stats::quantile(tot, 1 - prop, type = 1)
  a_all <- alpha_raw(cc)
  tab <- tibble::tibble(
    item = names(d),
    n = vapply(d, function(v) sum(!is.na(v)), integer(1)),
    mean = vapply(d, mean, numeric(1), na.rm = TRUE),
    sd = vapply(d, stats::sd, numeric(1), na.rm = TRUE),
    difficulty = vapply(cc, diffc, numeric(1)),
    rit = vapply(cc, function(v) safe_cor(v, tot), numeric(1)),
    rir = vapply(seq_len(k), function(j) safe_cor(cc[[j]], tot - cc[[j]]), numeric(1)),
    uli = vapply(cc, function(v) diffc(v[hi]) - diffc(v[lo]), numeric(1)),
    alpha_if_dropped = vapply(seq_len(k), function(j) alpha_raw(cc[, -j, drop = FALSE]), numeric(1)))
  tab$flag <- !is.na(tab$rir) & tab$rir < flag
  dis <- NULL
  if (!is.null(x$raw)) {
    raw_cc <- x$raw[stats::complete.cases(d), , drop = FALSE]
    brk <- unique(stats::quantile(tot, seq(0, 1, length.out = groups + 1), type = 1))
    grp <- cut(tot, brk, include.lowest = TRUE, labels = FALSE)
    lab <- c("Lower", if (groups == 3) "Middle" else paste("Group", seq_len(groups - 2) + 1), "Upper")
    lab <- lab[seq_len(max(grp))]
    dis <- do.call(rbind, lapply(seq_len(k), function(j) {
      opts <- sort(unique(stats::na.omit(x$raw[[j]])))
      do.call(rbind, lapply(seq_along(lab), function(g) {
        v <- raw_cc[[j]][grp == g]
        data.frame(item = names(d)[j], group = lab[g], option = as.character(opts),
                   correct = as.character(opts) == as.character(x$key[j]),
                   prop = vapply(opts, function(o) mean(v == o), numeric(1)),
                   stringsAsFactors = FALSE)
      }))
    }))
    dis$group <- factor(dis$group, levels = lab)
    dis <- tibble::as_tibble(dis)
  }
  structure(list(table = tab, distractors = dis, alpha = a_all, flag = flag,
                 n_complete = nrow(cc), type = x$type, data = x), class = "ctt_items")
}

safe_cor <- function(a, b) {
  if (stats::sd(a) == 0 || stats::sd(b) == 0) return(NA_real_)
  stats::cor(a, b)
}

alpha_raw <- function(d) {
  d <- as.matrix(d)
  k <- ncol(d)
  if (k < 2) return(NA_real_)
  v <- stats::var(d)
  k / (k - 1) * (1 - sum(diag(v)) / sum(v))
}

#' @method print ctt_items
#' @export
print.ctt_items <- function(x, ...) {
  cat(sprintf("Classical item analysis: %d items, %d complete cases, alpha = %s\n",
              nrow(x$table), x$n_complete, fmt(x$alpha, 3)))
  cat(sprintf("Flag: item-rest correlation below %s\n\n", x$flag))
  show <- as.data.frame(x$table)
  num <- c("mean", "sd", "difficulty", "rit", "rir", "uli", "alpha_if_dropped")
  show[num] <- lapply(show[num], function(v) round(v, 3))
  show$flag <- ifelse(x$table$flag, "check", "")
  print(show, row.names = FALSE)
  invisible(x)
}

#' @method tidy ctt_items
#' @export
tidy.ctt_items <- function(x, ...) x$table

#' Reliability coefficients from classical test theory
#'
#' Internal consistency of the total score: Coefficient alpha with a
#' confidence interval (Feldt, Woodruff and Salih, 1987), KR-20 and KR-21 for
#' 0/1 items, Guttman's lambda 2 and lambda 6, omega total from a one-factor
#' model, and the standard error of measurement (SEM) of the total score.
#' People with any missing item response are left out.
#'
#' @param x a [ctt_data()] object or a data frame of item responses.
#' @param conf confidence level for alpha's interval.
#' @return An object of class `ctt_reliability` with `table` (a tibble:
#'   `coefficient`, `estimate`, `lower`, `upper`), `alpha`, `sem`, `sd`,
#'   `mean`, `n` and `k`.
#' @examples
#' ctt_reliability(Science)
#' @export
ctt_reliability <- function(x, conf = 0.95) {
  x <- as_ctt(x)
  cc <- as.matrix(x$items[stats::complete.cases(x$items), , drop = FALSE])
  n <- nrow(cc); k <- ncol(cc)
  if (n < 3) stop("Too few complete cases to estimate reliability.", call. = FALSE)
  v <- stats::var(cc)
  vt <- sum(v)
  a <- alpha_raw(cc)
  q <- (1 - conf) / 2
  df1 <- n - 1; df2 <- (n - 1) * (k - 1)
  a_lo <- 1 - (1 - a) * stats::qf(1 - q, df1, df2)
  a_hi <- 1 - (1 - a) * stats::qf(q, df1, df2)
  l1 <- 1 - sum(diag(v)) / vt
  off <- v; diag(off) <- 0
  l2 <- l1 + sqrt(k / (k - 1) * sum(off^2)) / vt
  r <- stats::cor(cc)
  smc <- safe(1 - 1 / diag(solve(r)), rep(NA_real_, k))
  l6 <- 1 - sum((1 - smc) * diag(v)) / vt
  om <- safe({
    f <- psych::fa(r, nfactors = 1, n.obs = n, fm = "minres")
    lam <- as.numeric(f$loadings)
    sum(lam)^2 / (sum(lam)^2 + sum(1 - lam^2))
  }, NA_real_)
  rows <- list(c("Coefficient alpha", a, a_lo, a_hi))
  if (x$type == "binary") {
    p <- colMeans(cc); m <- sum(p)
    kr21 <- k / (k - 1) * (1 - m * (k - m) / (k * vt))
    rows <- c(rows, list(c("KR-20", a, a_lo, a_hi), c("KR-21", kr21, NA, NA)))
  }
  rows <- c(rows, list(c("Guttman lambda 2", l2, NA, NA), c("Guttman lambda 6", l6, NA, NA),
                       c("Omega total (one factor)", om, NA, NA)))
  tab <- tibble::tibble(coefficient = vapply(rows, `[`, "", 1),
                        estimate = as.numeric(vapply(rows, `[`, "", 2)),
                        lower = as.numeric(vapply(rows, `[`, "", 3)),
                        upper = as.numeric(vapply(rows, `[`, "", 4)))
  sdx <- sqrt(vt)
  structure(list(table = tab, alpha = a, sem = sdx * sqrt(1 - a), sd = sdx,
                 mean = sum(colMeans(cc)), n = n, k = k, conf = conf, type = x$type,
                 max_score = k * x$max, min_score = k * x$min),
            class = "ctt_reliability")
}

#' @method print ctt_reliability
#' @export
print.ctt_reliability <- function(x, ...) {
  cat(sprintf("Reliability of the total score: %d items, %d complete cases\n\n", x$k, x$n))
  show <- as.data.frame(x$table)
  show[-1] <- lapply(show[-1], function(v) round(v, 3))
  print(show, row.names = FALSE, na.print = "")
  cat(sprintf("\nTotal score: Mean %s, SD %s, SEM %s (based on alpha)\n",
              fmt(x$mean), fmt(x$sd), fmt(x$sem)))
  invisible(x)
}

#' @method tidy ctt_reliability
#' @export
tidy.ctt_reliability <- function(x, ...) x$table

#' Score band from the standard error of measurement
#'
#' The range in which a person's true score is likely to lie, given their
#' observed total score: `score +/- z * SEM`.
#'
#' @param x a `ctt_reliability` object from [ctt_reliability()].
#' @param score one or more observed total scores.
#' @param conf confidence level, for example 0.68 (one SEM) or 0.95.
#' @return A tibble with `score`, `lower` and `upper`.
#' @examples
#' rel <- ctt_reliability(Science)
#' score_band(rel, c(10, 12))
#' @export
score_band <- function(x, score, conf = 0.95) {
  if (!inherits(x, "ctt_reliability")) stop("`x` must come from ctt_reliability().", call. = FALSE)
  z <- stats::qnorm(1 - (1 - conf) / 2)
  tibble::tibble(score = score, lower = pmax(score - z * x$sem, x$min_score),
                 upper = pmin(score + z * x$sem, x$max_score))
}

#' Split-half reliability
#'
#' Splits the items into two halves, correlates the half scores and steps the
#' correlation up to the full test length with the Spearman-Brown formula.
#' `"odd-even"` puts items 1, 3, 5, ... in one half; `"first-last"` puts the
#' first half of the items in one half; `"random"` draws a random split;
#' `"all"` looks at every possible split (or 10,000 random ones for long
#' tests) with [psych::splitHalf()] and reports their spread.
#'
#' @param x a [ctt_data()] object or a data frame of item responses.
#' @param type how to split the items; see Details.
#' @param seed optional random seed for `type = "random"` and `"all"`.
#' @return An object of class `ctt_split`: A list with `type`, `r` (the
#'   correlation between the half scores), `reliability` (Spearman-Brown
#'   corrected), `halves` (the item names in each half) and, for
#'   `type = "all"`, `all` (the corrected split-half of every split tried)
#'   with `min`, `max` and `mean`.
#' @examples
#' split_half(Science)
#' split_half(Science, "all")
#' @export
split_half <- function(x, type = c("odd-even", "first-last", "random", "all"), seed = NULL) {
  x <- as_ctt(x)
  type <- match.arg(type)
  cc <- x$items[stats::complete.cases(x$items), , drop = FALSE]
  k <- ncol(cc)
  if (k < 2) stop("Split-half reliability needs at least two items.", call. = FALSE)
  if (!is.null(seed)) set.seed(seed)
  if (type == "all") {
    sp <- suppressWarnings(psych::splitHalf(cc, raw = TRUE, n.sample = 10000))
    vals <- as.numeric(sp$raw)
    return(structure(list(type = type, all = vals, min = min(vals), max = max(vals),
                          mean = mean(vals), reliability = mean(vals),
                          r = NA_real_, halves = NULL, n = nrow(cc), k = k),
                     class = "ctt_split"))
  }
  idx <- switch(type,
    `odd-even` = seq(1, k, by = 2),
    `first-last` = seq_len(ceiling(k / 2)),
    random = sort(sample.int(k, ceiling(k / 2))))
  h1 <- rowSums(cc[, idx, drop = FALSE]); h2 <- rowSums(cc[, -idx, drop = FALSE])
  r <- stats::cor(h1, h2)
  structure(list(type = type, r = r, reliability = spearman_brown_rel(r, 2),
                 halves = list(names(cc)[idx], names(cc)[-idx]), n = nrow(cc), k = k),
            class = "ctt_split")
}

#' @method print ctt_split
#' @export
print.ctt_split <- function(x, ...) {
  if (x$type == "all") {
    cat(sprintf("Split-half reliability over %d splits of %d items\n", length(x$all), x$k))
    cat(sprintf("Mean %s, lowest %s, highest %s\n", fmt(x$mean, 3), fmt(x$min, 3), fmt(x$max, 3)))
  } else {
    cat(sprintf("Split-half reliability (%s split, %d items, %d complete cases)\n", x$type, x$k, x$n))
    cat("Half 1:", paste(x$halves[[1]], collapse = ", "), "\n")
    cat("Half 2:", paste(x$halves[[2]], collapse = ", "), "\n")
    cat(sprintf("Correlation between halves: %s\nCorrected with Spearman-Brown: %s\n",
                fmt(x$r, 3), fmt(x$reliability, 3)))
  }
  invisible(x)
}

spearman_brown_rel <- function(rel, k) k * rel / (1 + (k - 1) * rel)

#' Spearman-Brown prophecy formula
#'
#' Predicts the reliability of a test made `k` times as long (or short) with
#' items like the current ones, or the length needed to reach a `target`
#' reliability.
#'
#' @param rel the current reliability.
#' @param k length factor(s): 2 doubles the test, 0.5 halves it.
#' @param target target reliability (instead of `k`).
#' @param items optional current number of items, to report lengths in items.
#' @return A tibble with `k` (the length factor), `reliability` and, when
#'   `items` is given, `items` (the new number of items, rounded up when a
#'   target is given).
#' @examples
#' spearman_brown(0.87, k = 0.5, items = 16)       # half as many items
#' spearman_brown(0.87, target = 0.90, items = 16) # items needed for .90
#' @export
spearman_brown <- function(rel, k = NULL, target = NULL, items = NULL) {
  if (!is.numeric(rel) || length(rel) != 1 || rel <= 0 || rel >= 1)
    stop("`rel` must be a reliability between 0 and 1.", call. = FALSE)
  if (is.null(k) == is.null(target)) stop("Give either `k` or `target`.", call. = FALSE)
  if (!is.null(target)) {
    if (any(target <= 0 | target >= 1)) stop("`target` must be between 0 and 1.", call. = FALSE)
    k <- target * (1 - rel) / (rel * (1 - target))
    out <- tibble::tibble(k = k, reliability = target)
    if (!is.null(items)) out$items <- ceiling(k * items - 1e-8)
  } else {
    if (any(k <= 0)) stop("`k` must be positive.", call. = FALSE)
    out <- tibble::tibble(k = k, reliability = spearman_brown_rel(rel, k))
    if (!is.null(items)) out$items <- k * items
  }
  out
}

#' Criterion-related validity
#'
#' Correlates the total (or mean) score with each criterion, with a
#' confidence interval, and, when the reliabilities are known, corrects the
#' correlations for attenuation: The observed correlation divided by
#' the square root of the product of the two reliabilities, which is the correlation the
#' scores would have if both were measured without error. The item validity
#' index of each item is its standard deviation times its correlation with
#' the criterion: Items with a higher index add more to the score's validity.
#'
#' @param x a [ctt_data()] object with criteria.
#' @param criteria criterion columns to use. Defaults to all criteria in `x`.
#' @param score `"sum"` or `"mean"` of the items.
#' @param rel_scale reliability of the scale. Defaults to coefficient alpha.
#' @param rel_criteria optional reliabilities of the criteria, one per
#'   criterion, for the correction for attenuation. Use `NA` for a criterion
#'   whose reliability is unknown: Its corrected correlation is then `NA`.
#' @param conf confidence level.
#' @return An object of class `ctt_validity` with `table` (a tibble:
#'   `criterion`, `n`, `r`, `lower`, `upper`, `p.value`, `corrected`), `ivi`
#'   (a tibble: `item`, `criterion`, `r`, `ivi`), `score` and `rel_scale`.
#' @examples
#' set.seed(1)
#' d <- Science
#' d$criterion <- rowSums(Science) + rnorm(nrow(Science), 0, 3)
#' v <- ctt_validity(ctt_data(d, criteria = "criterion"))
#' v
#' @export
ctt_validity <- function(x, criteria = NULL, score = c("sum", "mean"), rel_scale = NULL,
                         rel_criteria = NULL, conf = 0.95) {
  if (!inherits(x, "ctt_data")) stop("`x` must be a ctt_data() object with `criteria`.", call. = FALSE)
  score <- match.arg(score)
  crit <- x$criteria
  if (!is.null(criteria)) {
    bad <- setdiff(criteria, names(crit))
    if (length(bad)) stop("Not a criterion in `x`: ", paste(bad, collapse = ", "), call. = FALSE)
    crit <- crit[, criteria, drop = FALSE]
  }
  crit <- crit[vapply(crit, is.numeric, logical(1))]
  if (!ncol(crit)) stop("No numeric criterion columns; set them with ctt_data(criteria = ).",
                        call. = FALSE)
  if (!is.null(rel_criteria) && length(rel_criteria) != ncol(crit))
    stop("`rel_criteria` needs one reliability per criterion (use NA for unknown ones).", call. = FALSE)
  if (!is.null(rel_criteria) && any(rel_criteria <= 0 | rel_criteria > 1, na.rm = TRUE))
    stop("Each value of `rel_criteria` must be above 0 and at most 1.", call. = FALSE)
  s <- if (score == "sum") rowSums(x$items) else rowMeans(x$items)
  if (is.null(rel_scale)) rel_scale <- ctt_reliability(x)$alpha
  tab <- do.call(rbind, lapply(seq_along(crit), function(j) {
    ok <- stats::complete.cases(s, crit[[j]])
    ct <- stats::cor.test(s[ok], crit[[j]][ok], conf.level = conf)
    corr <- if (is.null(rel_criteria)) NA_real_ else ct$estimate / sqrt(rel_scale * rel_criteria[j])
    data.frame(criterion = names(crit)[j], n = sum(ok), r = unname(ct$estimate),
               lower = ct$conf.int[1], upper = ct$conf.int[2], p.value = ct$p.value,
               corrected = unname(corr), stringsAsFactors = FALSE)
  }))
  ivi <- do.call(rbind, lapply(names(crit), function(cn) {
    do.call(rbind, lapply(names(x$items), function(it) {
      ok <- stats::complete.cases(x$items[[it]], crit[[cn]])
      r <- safe_cor(x$items[[it]][ok], crit[[cn]][ok])
      data.frame(item = it, criterion = cn, r = r, ivi = stats::sd(x$items[[it]][ok]) * r,
                 stringsAsFactors = FALSE)
    }))
  }))
  structure(list(table = tibble::as_tibble(tab), ivi = tibble::as_tibble(ivi), score = s,
                 score_type = score, criteria = crit, rel_scale = rel_scale,
                 rel_criteria = rel_criteria, conf = conf),
            class = "ctt_validity")
}

#' @method print ctt_validity
#' @export
print.ctt_validity <- function(x, ...) {
  cat(sprintf("Criterion-related validity of the %s score (scale reliability %s)\n\n",
              x$score_type, fmt(x$rel_scale, 3)))
  show <- as.data.frame(x$table)
  num <- c("r", "lower", "upper", "corrected")
  show[num] <- lapply(show[num], function(v) round(v, 3))
  show$p.value <- fmt_p(show$p.value)
  if (all(is.na(show$corrected))) show$corrected <- NULL
  print(show, row.names = FALSE)
  invisible(x)
}

#' @method tidy ctt_validity
#' @export
tidy.ctt_validity <- function(x, ...) x$table
