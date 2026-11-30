#' Standard setting: Angoff, modified Angoff, Yes/No and Bookmark
#'
#' Turns a standard-setting panel's judgments into cut scores, one round at a
#' time, and adopts them as the pipeline's cuts with [set_cuts()]. Each call
#' records a round, so the panel can see feedback, discuss and rate again; the
#' latest round gives the cuts.
#'
#' The methods:
#'
#' * `"angoff"`: The original Angoff (1971) method. For each item, each
#'   panelist estimates the probability that a borderline (minimally
#'   competent) candidate answers correctly, or the percentage of 100 such
#'   candidates who would. A panelist's cut is the sum of the ratings (the
#'   borderline candidate's expected score), and the panel's cut is the mean.
#'   One round, with no feedback between rounds.
#' * `"modified_angoff"`: The same ratings over two or more rounds. After each
#'   round, `p$standards$feedback` lists the items to discuss (largest
#'   disagreement first), with the panel's mean rating next to the model's
#'   probability for a candidate at the panel's cut and the observed
#'   proportion correct; `p$standards$impact` gives the share of test takers
#'   in each category. Panelists then discuss and rate again.
#' * `"yes_no"`: Impara and Plake's (1997) Yes/No variant: Each rating is 1
#'   (the borderline candidate would answer correctly) or 0. For polytomous
#'   items the rating is the whole-number score the borderline candidate
#'   would reach.
#' * `"bookmark"`: The Bookmark method (Mitzel et al., 2001). Panelists page
#'   through the ordered item booklet from [item_map()] and place a bookmark
#'   on the first page that a borderline candidate would not master with
#'   probability `rp`. The cut is the location of the page before the
#'   bookmark (`bookmark_cut = "before"`), of the bookmarked page (`"at"`), or
#'   midway between them (`"midpoint"`). The panel's cut is the median.
#'   The response probability can be changed to match the test format, for
#'   example `rp = 0.5`, or adjusted for guessing with `rp_rule = "guessing"`
#'   (see [item_map()]). Use the same booklet the panel saw.
#'
#' The Beuk (1984) compromise is a reality check for the Angoff methods,
#' which use no test-taker data: Panelists also estimate the pass rate they
#' expect (the share of test takers at or above the cut), in `pass_rates` or
#' a `pass_rate` column of `ratings`. A line through the panel's mean cut and
#' mean expected pass rate, with slope the ratio of the standard deviations
#' of the expected pass rates and the cuts, meets the curve of pass rates by
#' cut (from the observed summed scores, or the model's score
#' distribution when responses are missing or a form is used). The summed
#' score where they meet is the Beuk compromise, in `p$standards$beuk` next to
#' the panel's cut and the pass rate at it. It is reported every round; with
#' `compromise = "beuk"` it is also the adopted cut. A large gap between the
#' panel's expected pass rate and the pass rate at its cut is flagged
#' (`pass_rate_gap`).
#'
#' For Angoff ratings of a polytomous item, the rating is the expected item
#' score of the borderline candidate, between 0 and the maximum score (the
#' extended Angoff method).
#'
#' Every round reports, for each cut, the panel's cut on both scales
#' (Angoff cuts are summed on the raw-score scale and converted to ability
#' through the test characteristic curve; Bookmark cuts go the other way),
#' the spread of panelists' cuts, and the standard error of judgment (SEJ):
#' The standard deviation of panelists' cuts over the square root of their
#' number, or of table cuts when `ratings` has a `table` column (tables are
#' the independent units when a panel works in small groups). For a median
#' the SEJ is multiplied by 1.253. `adjust` moves the adopted cut by that
#' many SEJs; some programmes set the cut one SEJ below the panel's
#' recommendation (`adjust = -1`). For Angoff ratings each round also gives
#' the panel's reliability, Shrout and Fleiss's (1979) ICC(2,1) and ICC(2,k)
#' over items.
#'
#' The checks, added to the cut-score stage (thresholds from [mv_rules()]):
#'
#' * `panel_agreement` (info): The panelists' cuts have a standard deviation
#'   (in ability units) above `panel_sd`.
#' * `cut_sej` (review): The SEJ is more than `cut_se_ratio` times the
#'   standard error of measurement at the cut. Cohen, Kane and Crooks (1999)
#'   suggest an SEJ no larger than half the SEM; a larger or more
#'   experienced panel helps.
#' * `rater_consistency` (info): An Angoff panelist whose ratings correlate
#'   less than `rater_cor` with the model's item probabilities at the
#'   panelist's own cut: The panelist's ratings do not follow the items'
#'   difficulty (van der Linden, 1982).
#' * `cut_order` (review): A panelist's cuts are not in increasing order.
#' * `pass_rate_gap` (info): With expected pass rates, the panel's mean
#'   expected pass rate and the pass rate at its cut differ by more than
#'   `pass_rate_gap`.
#'
#' Plus the decision-quality checks of [set_cuts()] for the adopted cuts.
#'
#' @param p a calibrated pipeline from [calibrate()].
#' @param ratings the panel's judgments for this round. For the Angoff
#'   methods, a data frame with columns `panelist`, `item` and `rating`, and
#'   optionally `cut` (number or label of the cut, when there is more than
#'   one) and `table`; or a matrix with one row per panelist and one column
#'   per item (named as the items), for one cut. Ratings are probabilities,
#'   or percentages from 0 to 100 when all items are dichotomous. For the
#'   Bookmark method, a data frame with columns `panelist` and `page`, and
#'   optionally `cut` and `table`; or a matrix of pages with one row per
#'   panelist and one column per cut. [rating_sheet()] makes an empty form.
#' @param method `"angoff"`, `"modified_angoff"`, `"yes_no"` or `"bookmark"`.
#' @param round the round number. Defaults to the next round; giving the
#'   number of an earlier round replaces it.
#' @param labels names of the categories, one more than the number of cuts.
#' @param scale the scale on which the cuts are adopted in [set_cuts()]:
#'   Defaults to `"raw"` for the Angoff methods and `"theta"` for Bookmark.
#' @param rp,rp_rule,guess the response probability of the ordered item
#'   booklet (Bookmark), passed to [item_map()]: `rp` is the target success
#'   probability (two thirds by default; 0.50 is also common), and
#'   `rp_rule = "guessing"` adjusts it for items a test taker can guess.
#' @param bookmark_cut where a bookmark puts the cut: `"before"`, `"at"` or
#'   `"midpoint"` (see Details).
#' @param center how panelists' cuts are combined: `"mean"` (the default for
#'   the Angoff methods) or `"median"` (the default for Bookmark).
#' @param adjust number of SEJs added to the panel's cut before it is
#'   adopted, for example `-1`. Defaults to 0.
#' @param pass_rates optional expected pass rates for the Beuk compromise
#'   (Angoff methods): A data frame with columns `panelist` and `pass_rate`
#'   (proportion or percentage), and `cut` when there is more than one; or a
#'   numeric vector named by panelist. A `pass_rate` column in `ratings` (on
#'   any row of the panelist and cut) works too.
#' @param compromise `"none"` (adopt the panel's cut) or `"beuk"` (adopt the
#'   Beuk compromise).
#' @param form optional fixed form number from [assemble_forms()].
#' @param theta optional population of abilities for the impact and decision
#'   quality (defaults to the calibration sample's EAP estimates).
#' @return The pipeline with `p$standards`: A list with `panel` (the panel's
#'   cut, spread and SEJ for each round and cut), `panelists` (every
#'   panelist's cut in every round), `impact` (share of test takers in each
#'   category, overall and by group, for each round), `feedback` (item
#'   feedback for the Angoff methods, latest round), `reliability` (ICCs
#'   for the Angoff methods) and, with expected pass rates, `beuk` (the Beuk
#'   compromise for each round and cut) and `score_curve` (pass rate by
#'   summed score); and `p$cuts` from [set_cuts()].
#' @references
#' Beuk, C. H. (1984). A method for reaching a compromise between absolute
#' and relative standards in examinations. *Journal of Educational
#' Measurement, 21*(2), 147-152.
#'
#' Angoff, W. H. (1971). Scales, norms, and equivalent scores. In R. L.
#' Thorndike (Ed.), *Educational measurement* (2nd ed., pp. 508-600).
#' American Council on Education.
#'
#' Cohen, A. S., Kane, M. T., & Crooks, T. J. (1999). A generalized
#' examinee-centered method for setting standards on achievement tests.
#' *Applied Measurement in Education, 12*(4), 343-366.
#'
#' Impara, J. C., & Plake, B. S. (1997). Standard setting: An alternative
#' approach. *Journal of Educational Measurement, 34*(4), 353-366.
#'
#' Mitzel, H. C., Lewis, D. M., Patz, R. J., & Green, D. R. (2001). The
#' Bookmark procedure: Psychological perspectives. In G. J. Cizek (Ed.),
#' *Setting performance standards* (pp. 249-281). Erlbaum.
#'
#' Shrout, P. E., & Fleiss, J. L. (1979). Intraclass correlations: Uses in
#' assessing rater reliability. *Psychological Bulletin, 86*(2), 420-428.
#'
#' van der Linden, W. J. (1982). A latent trait method for determining
#' intrajudge inconsistency in the Angoff and Nedelsky techniques of standard
#' setting. *Journal of Educational Measurement, 19*(4), 295-308.
#' @seealso [rating_sheet()] for an empty rating form, [item_map()] for the
#'   ordered item booklet, [gg_standards()] to plot the rounds.
#' @examples
#' \donttest{
#' p <- add_responses(mv_pipeline(), certexam, items = 3:34, key = certexam_key)
#' p <- calibrate(drop_items(p, "Q14"), model = "2PL")
#'
#' # Modified Angoff: Six panelists rate every item, in two rounds
#' set.seed(1)
#' r1 <- rating_sheet(p, panelists = 6, labels = c("Fail", "Pass"))
#' r1$rating <- round(runif(nrow(r1), 0.4, 0.9), 2)
#' p <- set_standards(p, r1, method = "modified_angoff", labels = c("Fail", "Pass"))
#' p$standards$feedback         # items to discuss before round 2
#' r2 <- r1
#' r2$rating <- (r1$rating + 0.6) / 2   # ratings move toward consensus
#' # Beuk reality check: Each panelist's expected pass rate (%)
#' expected <- c("1" = 70, "2" = 60, "3" = 75, "4" = 65, "5" = 55, "6" = 70)
#' p <- set_standards(p, r2, method = "modified_angoff", labels = c("Fail", "Pass"),
#'                    pass_rates = expected)
#' p$standards$panel
#' p$standards$beuk
#' gg_standards(p, type = "beuk")
#' gg_standards(p)
#'
#' # Bookmark: Pages from the ordered item booklet
#' item_map(p)
#' bm <- data.frame(panelist = 1:6, page = c(14, 16, 15, 18, 13, 16))
#' p <- set_standards(p, bm, method = "bookmark", labels = c("Fail", "Pass"))
#' p$cuts$table
#' }
#' @export
set_standards <- function(p, ratings, method = c("angoff", "modified_angoff", "yes_no", "bookmark"),
                          round = NULL, labels = NULL, scale = NULL, rp = 0.67,
                          rp_rule = c("fixed", "guessing"), guess = NULL,
                          bookmark_cut = c("before", "at", "midpoint"), center = NULL,
                          adjust = 0, pass_rates = NULL, compromise = c("none", "beuk"),
                          form = NULL, theta = NULL) {
  check_pipeline(p)
  cl <- match.call()
  method <- match.arg(method)
  bookmark_cut <- match.arg(bookmark_cut)
  rp_rule <- match.arg(rp_rule)
  compromise <- match.arg(compromise)
  if (is.null(p$model)) stop("Calibrate the pipeline with calibrate() first.", call. = FALSE)
  enforce_gate(p, "cuts")
  angoff <- method != "bookmark"
  if (is.null(center)) center <- if (angoff) "mean" else "median"
  center <- match.arg(center, c("mean", "median"))
  if (is.null(scale)) scale <- if (angoff) "raw" else "theta"
  scale <- match.arg(scale, c("theta", "raw"))
  if (!is.numeric(adjust) || length(adjust) != 1L || is.na(adjust))
    stop("`adjust` must be a single number of SEJs.", call. = FALSE)

  prev <- p$standards
  # a new study starts when the form or the kind of method changes
  if (!is.null(prev) && (!identical(prev$form, form) ||
                         (prev$method == "bookmark") != (method == "bookmark"))) prev <- NULL
  rounds_done <- if (is.null(prev)) integer(0) else unique(prev$panel$round)
  if (is.null(round)) round <- if (length(rounds_done)) max(rounds_done) + 1L else 1L
  round <- as.integer(round)
  if (method == "angoff" && round > 1L)
    stop(paste("The original Angoff method has one round. For more rounds with feedback",
               "and discussion, use method = \"modified_angoff\"."), call. = FALSE)

  items <- cut_items(p, form)
  r <- standard_ratings(ratings, method, items, labels)
  nc <- r$n_cuts
  if (is.null(labels)) labels <- prev$labels %||% paste("Level", seq_len(nc + 1L))
  if (length(labels) != nc + 1L)
    stop(sprintf("Give %d labels, one more than the number of cuts.", nc + 1L), call. = FALSE)

  booklet <- if (!angoff) item_map(p, rp = rp, form = form, rp_rule = rp_rule, guess = guess)
  pan <- if (angoff) angoff_panelists(r$data, items, method) else
    bookmark_panelists(r$data, booklet, items, bookmark_cut)
  panel <- panel_cuts(pan, items, center, nc, angoff)
  pr <- standard_pass_rates(pass_rates, ratings, r$data, labels)
  if (!angoff && (!is.null(pr) || compromise == "beuk"))
    stop("The Beuk compromise works with the Angoff methods.", call. = FALSE)
  if (compromise == "beuk" && is.null(pr))
    stop(paste("The Beuk compromise needs each panelist's expected pass rate: Give `pass_rates`,",
               "or a `pass_rate` column in `ratings`."), call. = FALSE)
  beuk <- curve <- NULL
  if (!is.null(pr)) {
    curve <- score_pass_curve(p, items, form, theta)
    pan$pass_rate <- pr$pass_rate[match(paste(pan$panelist, pan$cut), paste(pr$panelist, pr$cut))]
    beuk <- beuk_compromise(pan, curve, items, nc)
    beuk$label <- labels[-1]
    if (compromise == "beuk") {
      if (anyNA(beuk$beuk_raw))
        stop("The Beuk line does not cross the pass-rate curve; the compromise is undefined.",
             call. = FALSE)
      if (is.unsorted(beuk$beuk_raw, strictly = TRUE))
        stop("The Beuk compromise cuts are not in increasing order.", call. = FALSE)
    }
  }
  if (is.unsorted(panel$theta, strictly = TRUE) || anyNA(panel$theta))
    stop("The panel's cuts are not in increasing order; check the ratings of each cut.",
         call. = FALSE)
  sem <- 1 / sqrt(colSums(pool_info(items, panel$theta)))
  panel$sem <- sem
  panel$sej_ratio <- panel$sej_theta / sem
  panel$label <- labels[-1]

  # the adopted cut, moved by `adjust` SEJs
  if (adjust != 0 && anyNA(panel$sej_theta))
    stop("`adjust` needs a standard error of judgment, so at least two panelists (or tables).",
         call. = FALSE)
  adopted <- if (compromise == "beuk") {
    if (scale == "raw") beuk$beuk_raw else beuk$beuk_theta
  } else if (scale == "raw") panel$raw else panel$theta
  if (adjust != 0)
    adopted <- adopted + adjust * if (scale == "raw") panel$sej_raw else panel$sej_theta
  if (scale == "raw") adopted <- pmin(pmax(adopted, 1e-8), sum(items$ncat - 1L))
  panel$adopted <- adopted
  pop <- impact_population(p, theta)
  impact_theta <- if (scale == "raw")
    vapply(adopted, function(x) tcc_safe(items, x), numeric(1)) else adopted
  impact <- standard_impact(pop, impact_theta, labels)

  feedback <- reliability <- NULL
  if (angoff) {
    feedback <- angoff_feedback(r$data, items, panel, p, form)
    reliability <- angoff_icc(r$data, items)
  }

  # flags for this round
  out <- list()
  add <- function(...) out[[length(out) + 1L]] <<- new_flag("cuts", ...)
  ru <- p$rules
  tgt <- sprintf("cut %d (%s)", seq_len(nc), labels[-1])
  wide <- !is.na(panel$sd_theta) & panel$sd_theta > ru$panel_sd
  add("panel_agreement", tgt[wide], sprintf("panel SD = %.2f (round %d)", panel$sd_theta[wide], round),
      sprintf("SD <= %s", ru$panel_sd), "info",
      "Panelists disagree; discuss the items with the widest ratings and rate again.")
  big <- !is.na(panel$sej_ratio) & panel$sej_ratio > ru$cut_se_ratio
  add("cut_sej", tgt[big], sprintf("SEJ = %.2f, SEM = %.2f", panel$sej_theta[big], sem[big]),
      sprintf("SEJ <= %s x SEM", ru$cut_se_ratio), "review",
      "The cut depends too much on who sat on the panel; add panelists or tables, or run another round.")
  if (angoff) {
    low <- !is.na(pan$consistency) & pan$consistency < ru$rater_cor
    add("rater_consistency",
        sprintf("panelist %s, %s", pan$panelist[low], tgt[pan$cut[low]]),
        sprintf("r = %.2f", pan$consistency[low]), sprintf("r >= %s", ru$rater_cor), "info",
        "The panelist's ratings do not follow item difficulty; review the borderline candidate and the item data with the panelist.")
  }
  if (!is.null(beuk)) {
    gap <- abs(beuk$mean_pass_rate - beuk$pass_rate_at_cut)
    far <- !is.na(gap) & gap > ru$pass_rate_gap
    add("pass_rate_gap", tgt[far],
        sprintf("panel expects %.0f%% to pass; %.0f%% pass at its cut", 100 * beuk$mean_pass_rate[far],
                100 * beuk$pass_rate_at_cut[far]),
        sprintf("gap <= %s", ru$pass_rate_gap), "info",
        "The panel's cut and its expected pass rate disagree; show the panel the Beuk compromise and the score distribution before the final vote.")
  }
  if (nc > 1L) {
    th <- tapply(seq_len(nrow(pan)), pan$panelist, function(i) {
      x <- pan$theta[i][order(pan$cut[i])]
      length(x) > 1L && is.unsorted(x[!is.na(x)], strictly = TRUE)
    })
    bad <- names(th)[unlist(th)]
    add("cut_order", sprintf("panelist %s", bad), "cuts not increasing", "increasing cuts",
        "review", "The panelist's cuts cross; check which level each rating was meant for.")
  }

  p <- apply_cuts(p, cuts = adopted, scale = scale, labels = labels, panel = NULL,
                  form = form, theta = theta, extra = bind_flags(out))
  p$cuts$panel_sd <- panel$sd_theta
  p$cuts$standards <- sprintf("%s, round %d%s", standard_method_label(method), round,
                              if (compromise == "beuk") ", Beuk compromise" else "")

  keep <- function(old, new) {
    if (is.null(old)) return(as_tbl(new))
    as_tbl(rbind(as.data.frame(old)[old$round != round, , drop = FALSE], new))
  }
  panel_tab <- data.frame(round = round, method = method, cut = seq_len(nc), label = labels[-1],
                          n = panel$n, raw = panel$raw, theta = panel$theta,
                          sd_raw = panel$sd_raw, sd_theta = panel$sd_theta,
                          sej_raw = panel$sej_raw, sej_theta = panel$sej_theta,
                          sem = sem, adopted = adopted, stringsAsFactors = FALSE)
  pan_tab <- data.frame(round = round, method = method, panelist = pan$panelist,
                        table = pan$table, cut = pan$cut, label = labels[-1][pan$cut],
                        raw = pan$raw, theta = pan$theta, stringsAsFactors = FALSE)
  pan_tab$consistency <- if (angoff) pan$consistency else NA_real_
  pan_tab$pass_rate <- if (!is.null(pan$pass_rate)) pan$pass_rate else NA_real_
  beuk_tab <- if (!is.null(beuk)) data.frame(round = round, beuk, stringsAsFactors = FALSE)
  imp_tab <- data.frame(round = round, impact, stringsAsFactors = FALSE)
  rel_tab <- if (!is.null(reliability))
    data.frame(round = round, cut = reliability$cut, label = labels[-1][reliability$cut],
               reliability[, c("icc_single", "icc_panel")])
  p$standards <- list(
    method = method, labels = labels, scale = scale, center = center, adjust = adjust,
    compromise = compromise, rp = if (!angoff) rp, rp_rule = if (!angoff) rp_rule,
    bookmark_cut = if (!angoff) bookmark_cut, form = form,
    panel = keep(prev$panel, panel_tab),
    panelists = keep(prev$panelists, pan_tab),
    impact = keep(prev$impact, imp_tab),
    reliability = if (!is.null(rel_tab)) keep(prev$reliability, rel_tab) else prev$reliability,
    beuk = if (!is.null(beuk_tab)) keep(prev$beuk, beuk_tab) else prev$beuk,
    score_curve = curve,
    feedback = if (!is.null(feedback)) as_tbl(feedback),
    booklet = booklet)
  p$standards$panel <- p$standards$panel[order(p$standards$panel$round, p$standards$panel$cut), ]
  p <- log_event(p, "set standards",
                 sprintf("%s round %d: %s cuts at %s", standard_method_label(method), round, scale,
                         paste(round(adopted, 2), collapse = ", ")))
  p <- add_code(p, cl)
  if (p$verbose) {
    message(sprintf("%s, round %d, %d panelists:", standard_method_label(method), round,
                    length(unique(pan$panelist))))
    above <- impact[impact$group == "All", ]
    for (k in seq_len(nc))
      message(sprintf("  %s: raw %.1f (SEJ %.2f), theta %.2f (SEJ %.2f); %.0f%% at or above.",
                      labels[k + 1L], panel$raw[k], panel$sej_raw[k], panel$theta[k],
                      panel$sej_theta[k], 100 * sum(above$share[(k + 1L):(nc + 1L)])))
    if (!is.null(beuk))
      for (k in seq_len(nc))
        message(sprintf("  Beuk check, %s: Panel expects %.0f%% to pass, %.0f%% pass at its cut; Beuk compromise raw %.1f (%.0f%% pass).",
                        labels[k + 1L], 100 * beuk$mean_pass_rate[k], 100 * beuk$pass_rate_at_cut[k],
                        beuk$beuk_raw[k], 100 * beuk$beuk_pass_rate[k]))
  }
  report_stage_flags(p, "cuts")
  p
}

standard_method_label <- function(method)
  c(angoff = "Angoff", modified_angoff = "Modified Angoff", yes_no = "Yes/No Angoff",
    bookmark = "Bookmark")[[method]]

#' Empty rating form for a standard-setting panel
#'
#' Makes the form panelists fill in for [set_standards()]: One row per
#' panelist, cut and item for the Angoff methods, or per panelist and cut for
#' the Bookmark method, with an empty `rating` or `page` column. The Angoff
#' form also has a `pass_rate` column for the Beuk compromise: Each panelist
#' writes the expected pass rate on one of their rows for each cut (or leaves
#' it empty). Write it to a
#' spreadsheet with [utils::write.csv()], fill it in, and read it back.
#'
#' @param p a calibrated pipeline.
#' @param panelists number of panelists, or their names.
#' @param method `"angoff"` (also for modified Angoff and Yes/No) or
#'   `"bookmark"`.
#' @param labels names of the categories, one more than the number of cuts;
#'   the form has one block of rows for each cut.
#' @param tables optional table (small group) of each panelist.
#' @param form optional fixed form number from [assemble_forms()].
#' @return A data frame.
#' @examples
#' \donttest{
#' p <- calibrate(add_responses(mv_pipeline(), Science), model = "graded")
#' head(rating_sheet(p, panelists = c("Ana", "Ben", "Chen")))
#' rating_sheet(p, panelists = 3, method = "bookmark")
#' }
#' @export
rating_sheet <- function(p, panelists, method = c("angoff", "bookmark"),
                         labels = c("Fail", "Pass"), tables = NULL, form = NULL) {
  check_pipeline(p)
  method <- match.arg(method)
  if (is.null(p$model)) stop("Calibrate the pipeline with calibrate() first.", call. = FALSE)
  if (is.numeric(panelists) && length(panelists) == 1L) panelists <- seq_len(panelists)
  if (!is.null(tables) && length(tables) != length(panelists))
    stop("Give one table per panelist.", call. = FALSE)
  nc <- length(labels) - 1L
  if (nc < 1L) stop("Give at least two labels (one cut).", call. = FALSE)
  base <- data.frame(panelist = panelists, stringsAsFactors = FALSE)
  if (!is.null(tables)) base$table <- tables
  base <- base[rep(seq_len(nrow(base)), each = nc), , drop = FALSE]
  base$cut <- labels[-1][rep(seq_len(nc), length(panelists))]
  if (method == "bookmark") {
    base$page <- NA_integer_
    rownames(base) <- NULL
    return(base)
  }
  items <- cut_items(p, form)
  out <- base[rep(seq_len(nrow(base)), each = nrow(items)), , drop = FALSE]
  out$item <- rep(items$item, nrow(base))
  out$max_score <- rep(items$ncat - 1L, nrow(base))
  out$rating <- NA_real_
  out$pass_rate <- NA_real_
  rownames(out) <- NULL
  out
}

# Ratings in long form: panelist, cut (integer), table, item/page, rating
standard_ratings <- function(ratings, method, items, labels) {
  angoff <- method != "bookmark"
  if (is.matrix(ratings) || (is.data.frame(ratings) && !"panelist" %in% names(ratings))) {
    m <- as.matrix(ratings)
    pn <- rownames(m) %||% as.character(seq_len(nrow(m)))
    if (angoff) {
      if (is.null(colnames(m))) {
        if (ncol(m) != nrow(items))
          stop("Name the matrix columns by item, or give one column per item.", call. = FALSE)
        colnames(m) <- items$item
      }
      ratings <- data.frame(panelist = rep(pn, ncol(m)), item = rep(colnames(m), each = nrow(m)),
                            rating = as.numeric(m), cut = 1L, stringsAsFactors = FALSE)
    } else {
      ratings <- data.frame(panelist = rep(pn, ncol(m)), page = as.numeric(m),
                            cut = rep(seq_len(ncol(m)), each = nrow(m)), stringsAsFactors = FALSE)
    }
  }
  if (!is.data.frame(ratings)) stop("`ratings` must be a data frame or a matrix.", call. = FALSE)
  need <- if (angoff) c("panelist", "item", "rating") else c("panelist", "page")
  miss <- setdiff(need, names(ratings))
  if (length(miss))
    stop(sprintf("`ratings` needs the column%s %s.", if (length(miss) > 1) "s" else "",
                 paste0("`", miss, "`", collapse = ", ")), call. = FALSE)
  d <- data.frame(panelist = as.character(ratings$panelist), stringsAsFactors = FALSE)
  d$table <- if ("table" %in% names(ratings)) as.character(ratings$table) else NA_character_
  cut <- if ("cut" %in% names(ratings)) ratings$cut else rep(1L, nrow(d))
  if (!is.numeric(cut)) {
    cut <- as.character(cut)
    lv <- if (!is.null(labels)) labels[-1] else unique(cut)
    if (anyNA(match(cut, lv)))
      stop(sprintf("Unknown cut label(s): %s.", paste(setdiff(cut, lv), collapse = ", ")),
           call. = FALSE)
    cut <- match(cut, lv)
  }
  d$cut <- as.integer(cut)
  nc <- max(d$cut)
  if (!identical(sort(unique(d$cut)), seq_len(nc)))
    stop("Cuts must be numbered 1, 2, ... (or given by label).", call. = FALSE)
  if (angoff) {
    d$item <- as.character(ratings$item)
    d$rating <- as.numeric(ratings$rating)
    unknown <- setdiff(d$item, items$item)
    if (length(unknown))
      stop(sprintf("Items not on the test: %s.", paste(utils::head(unknown, 5), collapse = ", ")),
           call. = FALSE)
    if (anyNA(d$rating)) stop("Some ratings are missing; every panelist rates every item.", call. = FALSE)
    key <- paste(d$panelist, d$cut, d$item)
    if (anyDuplicated(key)) stop("A panelist rated an item twice for the same cut.", call. = FALSE)
    maxs <- (items$ncat - 1L)[match(d$item, items$item)]
    if (all(items$ncat == 2L) && method != "yes_no" && any(d$rating > 1)) {
      if (any(d$rating > 100)) stop("Percentage ratings must be between 0 and 100.", call. = FALSE)
      d$rating <- d$rating / 100
    }
    if (any(d$rating < 0 | d$rating > maxs))
      stop("Ratings must be between 0 and the item's maximum score (1 for a right/wrong item).",
           call. = FALSE)
    if (method == "yes_no" && any(d$rating != round(d$rating)))
      stop("Yes/No ratings are 0 or 1 (whole scores for polytomous items).", call. = FALSE)
    n_items <- tapply(d$item, paste(d$panelist, d$cut), length)
    short <- names(n_items)[n_items < nrow(items)]
    if (length(short))
      stop(sprintf("Every panelist rates all %d items for each cut; incomplete: %s.",
                   nrow(items), paste(utils::head(short, 5), collapse = "; ")), call. = FALSE)
  } else {
    d$page <- as.numeric(ratings$page)
    if (anyNA(d$page)) stop("Some bookmarks are missing.", call. = FALSE)
    if (anyDuplicated(paste(d$panelist, d$cut)))
      stop("A panelist placed two bookmarks for the same cut.", call. = FALSE)
  }
  list(data = d, n_cuts = nc)
}

# Panelists' expected pass rates (proportions) for the Beuk compromise, from
# `pass_rates` or a `pass_rate` column of `ratings`; NULL when there are none
standard_pass_rates <- function(pass_rates, ratings, d, labels) {
  src <- pass_rates
  if (is.null(src) && is.data.frame(ratings) && "pass_rate" %in% names(ratings) &&
      any(!is.na(ratings$pass_rate)))
    src <- ratings
  if (is.null(src)) return(NULL)
  if (is.numeric(src) && !is.data.frame(src)) {
    if (is.null(names(src))) stop("Name the `pass_rates` vector by panelist.", call. = FALSE)
    src <- data.frame(panelist = names(src), pass_rate = unname(src), stringsAsFactors = FALSE)
  }
  if (!is.data.frame(src) || !all(c("panelist", "pass_rate") %in% names(src)))
    stop("`pass_rates` needs the columns `panelist` and `pass_rate`.", call. = FALSE)
  cut <- if ("cut" %in% names(src)) src$cut else rep(1L, nrow(src))
  if (!is.numeric(cut)) cut <- match(as.character(cut), labels[-1])
  x <- data.frame(panelist = as.character(src$panelist), cut = as.integer(cut),
                  pass_rate = as.numeric(src$pass_rate), stringsAsFactors = FALSE)
  x <- x[!is.na(x$pass_rate), , drop = FALSE]
  if (anyNA(x$cut)) stop("Unknown cut in the pass rates.", call. = FALSE)
  if (any(x$pass_rate > 1)) x$pass_rate <- x$pass_rate / 100
  if (any(x$pass_rate < 0 | x$pass_rate > 1))
    stop("Pass rates must be proportions (0 to 1) or percentages (0 to 100).", call. = FALSE)
  x <- unique(x)
  key <- paste(x$panelist, x$cut)
  if (anyDuplicated(key))
    stop("A panelist gave two different pass rates for the same cut.", call. = FALSE)
  need <- unique(paste(d$panelist, d$cut))
  miss <- setdiff(need, key)
  if (length(miss))
    stop(sprintf("Every panelist gives an expected pass rate for each cut; missing: %s.",
                 paste(utils::head(miss, 5), collapse = "; ")), call. = FALSE)
  x
}

# The share of test takers at or above each summed score: Observed scores of
# the calibration sample when every response is there, otherwise the model's
# score distribution over the population
score_pass_curve <- function(p, items, form, theta) {
  max_raw <- sum(items$ncat - 1L)
  dist <- NULL
  source <- "model"
  resp <- p$data$responses
  if (is.null(form) && is.null(theta) && !is.null(resp) && all(items$item %in% names(resp))) {
    sc <- rowSums(as.matrix(as.data.frame(resp)[, items$item, drop = FALSE]))
    sc <- sc[!is.na(sc)]
    if (length(sc) >= 30L) {
      dist <- as.numeric(table(factor(sc, levels = 0:max_raw))) / length(sc)
      source <- "observed"
    }
  }
  if (is.null(dist)) {
    pop <- impact_population(p, theta)
    dist <- colMeans(lord_wingersky(items, pop$theta))
  }
  data.frame(score = 0:max_raw, pass_rate = rev(cumsum(rev(dist))), source = source)
}

# Beuk (1984): The line through the panel's mean cut and mean expected pass
# rate, with slope sd(pass rates) / sd(cuts), meets the pass-rate curve at
# the compromise cut. The compromise gives way on both: A panel expecting
# more passes than the data give moves down this line to a lower cut and a
# lower pass rate, in proportion to how much the panelists varied on each.
beuk_compromise <- function(pan, curve, items, nc) {
  pass_at <- function(x) stats::approx(curve$score, curve$pass_rate, xout = x, rule = 2)$y
  rows <- lapply(seq_len(nc), function(k) {
    s <- pan[pan$cut == k, , drop = FALSE]
    kb <- mean(s$raw); vb <- mean(s$pass_rate)
    sk <- if (nrow(s) > 1L) stats::sd(s$raw) else 0
    sv <- if (nrow(s) > 1L) stats::sd(s$pass_rate) else 0
    cut <- if (sk == 0) kb else {
      f <- function(x) pass_at(x) - (vb + sv / sk * (x - kb))
      grid <- seq(0, max(curve$score), length.out = 2001L)
      fx <- f(grid)
      hit <- which(diff(sign(fx)) != 0)
      if (any(fx == 0)) grid[which(fx == 0)[1]]
      else if (!length(hit)) NA_real_
      else {
        i <- hit[which.min(abs(grid[hit] - kb))]
        stats::uniroot(f, grid[c(i, i + 1L)], tol = 1e-8)$root
      }
    }
    data.frame(cut = k, mean_cut = kb, mean_pass_rate = vb, sd_cut = sk, sd_pass_rate = sv,
               pass_rate_at_cut = pass_at(kb), beuk_raw = cut,
               beuk_theta = if (is.na(cut)) NA_real_ else tcc_safe(items, cut),
               beuk_pass_rate = if (is.na(cut)) NA_real_ else pass_at(cut),
               source = curve$source[1], stringsAsFactors = FALSE)
  })
  do.call(rbind, rows)
}

# Each panelist's Angoff cut: Sum of ratings, then ability through the TCC
angoff_panelists <- function(d, items, method) {
  grp <- unique(d[, c("panelist", "table", "cut")])
  grp$raw <- grp$theta <- grp$consistency <- NA_real_
  maxs <- items$ncat - 1L
  for (i in seq_len(nrow(grp))) {
    r <- d[d$panelist == grp$panelist[i] & d$cut == grp$cut[i], , drop = FALSE]
    r <- r[match(items$item, r$item), , drop = FALSE]
    grp$raw[i] <- sum(r$rating)
    grp$theta[i] <- tcc_safe(items, grp$raw[i], warn = sprintf("panelist %s", grp$panelist[i]))
    if (!is.na(grp$theta[i]) && nrow(items) >= 3L) {
      expected <- items_expected(items, grp$theta[i]) / maxs
      x <- r$rating / maxs
      grp$consistency[i] <- if (stats::sd(x) > 0 && stats::sd(expected) > 0)
        stats::cor(x, expected) else NA_real_
    }
  }
  grp
}

# Each panelist's Bookmark cut from the ordered item booklet
bookmark_panelists <- function(d, booklet, items, where) {
  loc <- booklet$theta
  n <- sum(!is.na(loc))
  ok <- switch(where, before = d$page >= 2 & d$page <= n + 1, at = d$page >= 1 & d$page <= n,
               midpoint = d$page >= 2 & d$page <= n)
  ok <- ok & d$page == round(d$page)
  if (any(!ok))
    stop(sprintf(paste("Bookmark page(s) %s are outside the booklet; with bookmark_cut = \"%s\"",
                       "pages run from %d to %d."),
                 paste(unique(d$page[!ok]), collapse = ", "), where,
                 if (where == "at") 1L else 2L, if (where == "before") n + 1L else n),
         call. = FALSE)
  d$theta <- switch(where, before = loc[d$page - 1], at = loc[d$page],
                    midpoint = (loc[d$page - 1] + loc[d$page]) / 2)
  d$raw <- test_tcc(items, d$theta)
  d
}

# The panel's cut and standard error of judgment for each cut
panel_cuts <- function(pan, items, center, nc, angoff_scale) {
  agg <- if (center == "mean") function(x) mean(x, na.rm = TRUE) else
    function(x) stats::median(x, na.rm = TRUE)
  rows <- lapply(seq_len(nc), function(k) {
    s <- pan[pan$cut == k, , drop = FALSE]
    x <- if (angoff_scale) s$raw else s$theta
    cut <- agg(x)
    units <- if (any(!is.na(s$table)) && length(unique(s$table[!is.na(s$table)])) >= 2L)
      tapply(x, s$table, agg) else x
    units <- units[!is.na(units)]
    sej <- if (length(units) >= 2L)
      stats::sd(units) / sqrt(length(units)) * (if (center == "median") sqrt(pi / 2) else 1) else NA_real_
    if (angoff_scale) {
      raw <- cut; theta <- tcc_safe(items, raw)
    } else {
      theta <- cut; raw <- test_tcc(items, theta)
    }
    slope <- if (is.na(theta)) NA_real_ else
      (test_tcc(items, theta + 1e-4) - test_tcc(items, theta - 1e-4)) / 2e-4
    data.frame(n = nrow(s), raw = raw, theta = theta,
               sd_raw = stats::sd(s$raw, na.rm = TRUE), sd_theta = stats::sd(s$theta, na.rm = TRUE),
               sej_raw = if (angoff_scale) sej else sej * slope,
               sej_theta = if (angoff_scale) sej / slope else sej)
  })
  do.call(rbind, rows)
}

# Ability at an expected raw score, NA (with a warning) when the score is out
# of reach (below the guessing floor or at the maximum)
tcc_safe <- function(items, x, warn = NULL) {
  out <- tryCatch(tcc_inverse(items, x), error = function(e) NA_real_)
  if (is.na(out) && !is.null(warn))
    warning(sprintf("The cut of %s (%.2f) is outside the scores the model can reach; it is left out.",
                    warn, x), call. = FALSE)
  out
}

# expected score on each item at one ability
items_expected <- function(items, theta) {
  vapply(seq_len(nrow(items)), function(j) {
    P <- item_probs(items$pars[[j]], items$itemtype[j], theta)
    drop(P %*% (seq_len(ncol(P)) - 1))
  }, numeric(1))
}

# abilities (and groups) of the population for impact data
impact_population <- function(p, theta) {
  if (!is.null(theta)) return(list(theta = theta[is.finite(theta)], group = NULL))
  th <- mirt::fscores(p$model, method = "EAP", verbose = FALSE)[, 1]
  if (!is.null(p$link) && p$link$method != "fixed") th <- p$link$A * th + p$link$B
  g <- p$data$group
  ok <- is.finite(th)
  list(theta = th[ok],
       group = if (!is.null(g) && length(g) == length(th)) as.character(g)[ok])
}

standard_impact <- function(pop, theta_cuts, labels) {
  one <- function(th, name) {
    cat <- findInterval(th, theta_cuts) + 1L
    data.frame(group = name, category = labels,
               share = as.numeric(table(factor(cat, levels = seq_along(labels)))) / length(th),
               stringsAsFactors = FALSE)
  }
  out <- one(pop$theta, "All")
  if (!is.null(pop$group))
    for (g in sort(unique(pop$group)))
      out <- rbind(out, one(pop$theta[pop$group == g], g))
  out
}

# Item feedback for the next Angoff round: Disagreement, the panel's mean
# rating, and what the model and the data say about a candidate at the cut
angoff_feedback <- function(d, items, panel, p, form) {
  maxs <- items$ncat - 1L
  pv <- NULL
  if (is.null(form) && !is.null(p$data$responses)) {
    resp <- as.data.frame(p$data$responses)
    pv <- vapply(items$item, function(it)
      if (it %in% names(resp)) mean(resp[[it]], na.rm = TRUE) else NA_real_, numeric(1))
  }
  rows <- lapply(seq_len(nrow(panel)), function(k) {
    s <- d[d$cut == k, , drop = FALSE]
    m <- tapply(s$rating, s$item, mean)[items$item]
    sdv <- tapply(s$rating, s$item, stats::sd)[items$item]
    model <- if (is.na(panel$theta[k])) NA_real_ else items_expected(items, panel$theta[k])
    data.frame(cut = k, label = panel$label[k], item = items$item, max_score = maxs,
               mean_rating = as.numeric(m), sd_rating = as.numeric(sdv),
               model_at_cut = model, observed = if (is.null(pv)) NA_real_ else as.numeric(pv),
               stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, rows)
  out$gap <- out$mean_rating - out$model_at_cut
  out[order(out$cut, -out$sd_rating / pmax(out$max_score, 1)), , drop = FALSE]
}

# Shrout and Fleiss ICC(2,1) and ICC(2,k): items are targets, panelists raters
angoff_icc <- function(d, items) {
  rows <- lapply(sort(unique(d$cut)), function(k) {
    s <- d[d$cut == k, , drop = FALSE]
    m <- tapply(s$rating, list(s$item, s$panelist), mean)
    n <- nrow(m); kk <- ncol(m)
    if (kk < 2L || n < 2L) return(data.frame(cut = k, icc_single = NA_real_, icc_panel = NA_real_))
    gm <- mean(m)
    msr <- kk * sum((rowMeans(m) - gm)^2) / (n - 1)
    msc <- n * sum((colMeans(m) - gm)^2) / (kk - 1)
    sse <- sum((m - outer(rowMeans(m), colMeans(m), "+") + gm)^2)
    mse <- sse / ((n - 1) * (kk - 1))
    data.frame(cut = k,
               icc_single = (msr - mse) / (msr + (kk - 1) * mse + kk * (msc - mse) / n),
               icc_panel = (msr - mse) / (msr + (msc - mse) / n))
  })
  do.call(rbind, rows)
}

#' Plot standard-setting rounds or the Beuk compromise
#'
#' `type = "rounds"`: One panel per cut, with each panelist's cut in each
#' round (grey points) and the panel's cut with a band of plus or minus two
#' standard errors of judgment. Rounds that move toward agreement show the
#' points closing in.
#'
#' `type = "beuk"` (latest round with expected pass rates): The pass rate at
#' every summed score (black curve), each panelist's cut and expected pass
#' rate (grey points), the Beuk line through the panel's means (blue), and
#' the compromise where they meet (red).
#'
#' @param p a pipeline after [set_standards()].
#' @param scale `"theta"` (ability) or `"raw"` (summed score), for
#'   `type = "rounds"`.
#' @param type `"rounds"` or `"beuk"`.
#' @return A ggplot object.
#' @examples
#' \donttest{
#' p <- add_responses(mv_pipeline(), certexam, items = 3:34, key = certexam_key)
#' p <- calibrate(drop_items(p, "Q14"), model = "2PL")
#' bm <- data.frame(panelist = 1:6, page = c(14, 16, 15, 18, 13, 16))
#' p <- set_standards(p, bm, method = "bookmark")
#' gg_standards(p)
#' }
#' @export
gg_standards <- function(p, scale = c("theta", "raw"), type = c("rounds", "beuk")) {
  check_pipeline(p)
  scale <- match.arg(scale)
  type <- match.arg(type)
  if (is.null(p$standards)) stop("Run set_standards() first.", call. = FALSE)
  if (type == "beuk") return(gg_beuk(p$standards))
  pan <- as.data.frame(p$standards$panelists)
  pnl <- as.data.frame(p$standards$panel)
  pan$y <- pan[[scale]]
  pnl$y <- pnl[[scale]]
  sej <- pnl[[paste0("sej_", scale)]]
  pnl$lo <- pnl$y - 2 * sej
  pnl$hi <- pnl$y + 2 * sej
  pan$round <- factor(pan$round)
  pnl$round <- factor(pnl$round, levels = levels(pan$round))
  pan$label <- factor(pan$label, levels = unique(pnl$label))
  pnl$label <- factor(pnl$label, levels = unique(pnl$label))
  ggplot2::ggplot(pan, ggplot2::aes(x = round, y = y)) +
    ggplot2::geom_errorbar(data = pnl, ggplot2::aes(ymin = lo, ymax = hi),
                           width = 0.15, colour = mv_colours[["primary"]], na.rm = TRUE) +
    ggplot2::geom_point(colour = mv_colours[["grey"]], alpha = 0.7, na.rm = TRUE,
                        position = ggplot2::position_jitter(width = 0.08, height = 0, seed = 1)) +
    ggplot2::geom_point(data = pnl, colour = mv_colours[["primary"]], size = 3.5, shape = 18) +
    ggplot2::facet_wrap(~label, scales = "free_y") +
    ggplot2::labs(x = "Round", y = if (scale == "theta") "Cut (ability)" else "Cut (summed score)",
                  title = "Standard setting by round",
                  subtitle = "Grey: Panelists. Blue: Panel cut, plus or minus 2 SEJ.") +
    theme_mirtverse()
}

gg_beuk <- function(st) {
  if (is.null(st$beuk)) stop("Give expected pass rates in set_standards() for the Beuk plot.",
                             call. = FALSE)
  last <- max(st$beuk$round)
  bk <- as.data.frame(st$beuk)
  bk <- bk[bk$round == last, , drop = FALSE]
  pan <- as.data.frame(st$panelists)
  pan <- pan[pan$round == last & !is.na(pan$pass_rate), , drop = FALSE]
  curve <- st$score_curve
  lv <- bk$label
  pan$label <- factor(pan$label, levels = lv)
  bk$label <- factor(bk$label, levels = lv)
  curve <- do.call(rbind, lapply(lv, function(l) data.frame(curve, label = l)))
  curve$label <- factor(curve$label, levels = lv)
  xr <- range(curve$score)
  line <- do.call(rbind, lapply(seq_len(nrow(bk)), function(i) {
    b <- bk[i, ]
    if (b$sd_cut == 0) return(NULL)
    x <- seq(xr[1], xr[2], length.out = 200)
    y <- b$mean_pass_rate + b$sd_pass_rate / b$sd_cut * (x - b$mean_cut)
    keep <- y >= 0 & y <= 1
    data.frame(x = x[keep], y = y[keep], label = b$label)
  }))
  g <- ggplot2::ggplot(curve, ggplot2::aes(x = score, y = pass_rate)) +
    ggplot2::geom_line(colour = "black") +
    ggplot2::geom_point(data = pan, ggplot2::aes(x = raw, y = pass_rate),
                        colour = mv_colours[["grey"]], alpha = 0.8, size = 2)
  if (!is.null(line) && nrow(line))
    g <- g + ggplot2::geom_line(data = line, ggplot2::aes(x = x, y = y),
                                colour = mv_colours[["primary"]], linewidth = 0.9)
  g + ggplot2::geom_point(data = bk, ggplot2::aes(x = mean_cut, y = mean_pass_rate),
                          colour = mv_colours[["primary"]], size = 3.5, shape = 18) +
    ggplot2::geom_point(data = bk[!is.na(bk$beuk_raw), , drop = FALSE],
                        ggplot2::aes(x = beuk_raw, y = beuk_pass_rate),
                        colour = mv_colours[["accent"]], size = 3.5) +
    ggplot2::facet_wrap(~label) +
    ggplot2::scale_y_continuous(labels = function(v) paste0(round(100 * v), "%"),
                                limits = c(0, 1)) +
    ggplot2::labs(x = "Cut (summed score)", y = "Pass rate",
                  title = sprintf("Beuk compromise, round %d", last),
                  subtitle = "Black: Pass rate at each cut. Grey: Panelists. Red: Compromise.") +
    theme_mirtverse()
}
