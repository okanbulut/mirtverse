#' HTML report of a classical test theory analysis
#'
#' Writes one self-contained HTML page with the whole classical analysis of
#' a test: Descriptives and response plots, the correlation heat map, item
#' analysis, reliability, split-half reliability and the Spearman-Brown
#' curve, criterion validity (when `x` has criteria) and DIF (when `dif` is
#' given), each with its plain-language interpretation. [launch_ctt()] uses
#' it for its report download.
#'
#' @param x a [ctt_data()] object.
#' @param file the HTML file to write.
#' @param title the report title.
#' @param rel_criteria optional reliabilities of the criteria, passed to
#'   [ctt_validity()].
#' @param dif optional [ctt_dif()] result to include.
#' @param code optional R code to show in the Reproducibility section.
#'   Defaults to the code that reproduces the report.
#' @param open open the report in a browser when it is written.
#' @return The path to the report, invisibly.
#' @examples
#' x <- ctt_data(nfc, items = sprintf("nfc%02d", 1:16), reverse = nfc_key,
#'               criteria = c("action_orientation", "effortful_control", "self_control"))
#' \donttest{
#' f <- ctt_report(x, tempfile(fileext = ".html"), open = FALSE)
#' }
#' @export
ctt_report <- function(x, file = "ctt-report.html", title = "Classical test theory report",
                       rel_criteria = NULL, dif = NULL, code = NULL,
                       open = interactive() && !isTRUE(getOption("mirtverse.dry_run"))) {
  x <- as_ctt(x)
  if (!is.null(dif) && !inherits(dif, "ctt_dif")) stop("`dif` must come from ctt_dif().", call. = FALSE)
  h <- htmltools::tags
  k <- ncol(x$items)
  desc <- ctt_describe(x)
  r <- ctt_cor(x)
  it <- ctt_items(x)
  rel <- ctt_reliability(x)
  sp <- split_half(x)
  has_crit <- any(vapply(x$criteria, is.numeric, logical(1)))
  v <- if (has_crit) safe(ctt_validity(x, rel_criteria = rel_criteria))
  sec <- c("Data", "Explore", "Correlations", "Item analysis", "Reliability", "Split-half",
           if (!is.null(v)) "Validity", if (!is.null(dif)) "Fairness (DIF)", "Reproducibility")
  tabfix <- function(df) {
    df <- as.data.frame(df)
    df[] <- lapply(df, function(v) if (is.logical(v)) ifelse(v, "yes", "") else v)
    df
  }
  sections <- list(
    h$header(h$h1(title),
             h$p(class = "meta", paste(format(Sys.time(), "%B %d, %Y"),
                                       paste("mirtverse", utils::packageVersion("mirtverse")),
                                       sep = " | "))),
    h$nav(class = "toc", h$strong("Contents"),
          h$ol(lapply(sec, function(s) h$li(h$a(href = paste0("#", anchor(s)), s))))),
    section("Data", pre_block(utils::capture.output(print(x)))),
    section("Explore",
            html_table(as.data.frame(desc$items)[, intersect(c("item", "n", "mean", "sd", "min", "max",
                                                               "skew", "kurtosis"), names(desc$items))]),
            plot_img(gg_responses(desc), 7.5, max(3, 0.28 * k + 1.4))),
    section("Correlations", interp_html(interpret(r)),
            if (k <= 40) plot_img(gg_cormat(r, labels = k <= 25), 7.5, min(8, max(4, 0.32 * k + 1.5)))),
    section("Item analysis", interp_html(interpret(it)),
            html_table(tabfix(it$table)), plot_img(gg_dd(it), 7.5, 4.5),
            if (!is.null(it$distractors)) {
              low <- it$table$item[order(it$table$rir)][seq_len(min(3, k))]
              list(h$h3("Distractors of the three least discriminating items"),
                   lapply(low, function(j) plot_img(gg_distractors(it, j), 7, 3.6)))
            }),
    section("Reliability", interp_html(interpret(rel)), html_table(rel$table),
            h$p(sprintf("Standard error of measurement: %s score points.", fmt(rel$sem)))),
    section("Split-half", interp_html(interpret(sp)),
            plot_img(gg_prophecy(rel$alpha, k, target = 0.90), 7, 3.8)))
  if (!is.null(v))
    sections <- c(sections, list(section("Validity", interp_html(interpret(v)), html_table(v$table),
      lapply(names(v$criteria), function(cn) plot_img(gg_validity(v, cn), 6.5, 3.6)))))
  if (!is.null(dif)) {
    sections <- c(sections, list(section("Fairness (DIF)", interp_html(interpret(dif)),
      html_table(tabfix(dif$table)),
      plot_img(gg_dif(dif), 7, max(3, 0.26 * nrow(dif$table) + 1.5)))))
  }
  if (is.null(code)) code <- c("library(mirtverse)", "# x <- ctt_data(data, ...)",
                               "ctt_report(x)")
  sections <- c(sections, list(section("Reproducibility",
    h$p("Run this code to reproduce the analysis:"), pre_block(code, code = TRUE),
    h$p(class = "meta", "Made with mirtverse."))))
  save_page(htmltools::tagList(sections), file, title = title)
  if (open) utils::browseURL(file)
  invisible(file)
}
