#' Launch the classical test theory app
#'
#' Opens a friendly, step-by-step app for a first look at a test with
#' classical test theory (CTT). It is meant for learners who are new to R:
#' Everything runs with clicks, each step explains the idea in plain words,
#' says what your result means, and shows the R code that produced it. The
#' steps are:
#'
#' 1. **Your data**: Load an example or your own file, pick the item columns,
#'    an answer key, criteria and groups.
#' 2. **Explore**: Response distributions and descriptive statistics.
#' 3. **Correlations**: A heat map of polychoric, tetrachoric or Pearson
#'    correlations, a table of the weakest and strongest item pairs, and help
#'    to find and reverse negatively worded items.
#' 4. **Item analysis**: Difficulty, discrimination, alpha if dropped and
#'    distractor analysis ([ctt_items()]).
#' 5. **Reliability**: Alpha, KR-20, omega, the standard error of
#'    measurement and score bands ([ctt_reliability()]).
#' 6. **Split-half**: Split-half reliability and the Spearman-Brown
#'    formula ([split_half()], [spearman_brown()]).
#' 7. **Validity**: Criterion correlations, correction for attenuation and
#'    the item validity index ([ctt_validity()]).
#' 8. **Fairness**: DIF with Mantel-Haenszel or logistic regression
#'    ([ctt_dif()]).
#' 9. **Report and next step**: Download an HTML report ([ctt_report()]) and
#'    an R script of the whole analysis, or continue in the IRT workbench
#'    ([launch_workbench()]) with the same items.
#'
#' The teaching text of each step is kept in Markdown files in the
#' package's `ctt/teach` folder. To use your own wording, copy that folder,
#' edit the files and set `options(mirtverse.ctt_teach = "path/to/folder")`
#' before launching the app.
#'
#' @param data optional data frame to start with, for example your own data
#'   already read into R.
#' @param ... passed to [shiny::runApp()] (e.g. `launch.browser`, `port`).
#' @return Runs the app. If you click "Continue in the IRT workbench", the
#'   workbench opens with the scored items when the CTT app closes.
#' @seealso The [classical test theory
#'   article](https://www.okanbulut.com/mirtverse/articles/ctt.html) shows
#'   the same analysis in R code.
#' @examples
#' if (interactive()) {
#'   launch_ctt()
#'   launch_ctt(nfc)
#' }
#' @export
launch_ctt <- function(data = NULL, ...) {
  res <- shiny::runApp(ctt_app(data), ...)
  if (is.list(res) && isTRUE(res$workbench)) {
    message("Opening the mirtverse IRT workbench with your items.")
    return(invisible(launch_workbench(res$data, ...)))
  }
  invisible(res)
}

#' @rdname launch_ctt
#' @export
ctt_app <- function(data = NULL) {
  if (!is.null(data) && !is.data.frame(data)) stop("`data` must be a data frame.", call. = FALSE)
  shiny::addResourcePath("ctt-www", system.file("ctt", "www", package = "mirtverse"))
  shiny::shinyApp(ctt_ui(), ctt_server(data))
}

# Examples -----------------------------------------------------------------

ctt_examples <- function() {
  list(
    nfc = list(label = "Need for Cognition: 16 rating items, 1,209 adults",
               data = function() mirtverse::nfc, code = "data <- nfc",
               items = sprintf("nfc%02d", 1:16),
               criteria = c("action_orientation", "effortful_control", "self_control"),
               groups = c("sex", "education"), key = "", missing = "",
               note = "Data: Grass et al. (2019), PLOS ONE, https://doi.org/10.1371/journal.pone.0220282"),
    sat12 = list(label = "SAT12: 32 multiple-choice items, 600 students",
                 data = function() as.data.frame(mirt::SAT12), code = "data <- SAT12",
                 items = names(mirt::SAT12), criteria = character(), groups = character(),
                 key = paste(sat12_key(), collapse = ", "), missing = "8",
                 note = "Data: The SAT12 example in the mirt package. 8 means no answer."),
    science = list(label = "Science: 4 rating items, 392 people",
                   data = function() as.data.frame(mirt::Science), code = "data <- Science",
                   items = names(mirt::Science), criteria = character(), groups = character(),
                   key = "", missing = "",
                   note = "Data: The Science example in the mirt package (Karlheinz and Melich, 1992).")
  )
}

ctt_steps <- c(data = "Your data", explore = "Explore", cor = "Correlations",
               items = "Item analysis", rel = "Reliability", split = "Split-half",
               valid = "Validity", dif = "Fairness (DIF)", report = "Wrap up")

# Teaching text ------------------------------------------------------------

ctt_teach_dir <- function() {
  getOption("mirtverse.ctt_teach", system.file("ctt", "teach", package = "mirtverse"))
}

ctt_teach <- function(name) {
  f <- file.path(ctt_teach_dir(), paste0(name, ".md"))
  if (!file.exists(f)) return(list(idea = NULL, try = NULL))
  txt <- paste(readLines(f, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  parts <- strsplit(txt, "<!-- try -->", fixed = TRUE)[[1]]
  list(idea = shiny::markdown(parts[1]),
       try = if (length(parts) > 1 && nzchar(trimws(parts[2]))) shiny::markdown(parts[2]))
}

# UI helpers ---------------------------------------------------------------

ctt_idea_card <- function(name) {
  t <- ctt_teach(name)
  shiny::div(
    shiny::div(class = "ctt-idea", shiny::h5(class = "ctt-box-title", "The idea"), t$idea),
    if (!is.null(t$try)) shiny::div(class = "ctt-try", shiny::h5(class = "ctt-box-title", "Try this"), t$try))
}

ctt_card <- function(title, ...) {
  bslib::card(class = "ctt-card", bslib::card_header(title), bslib::card_body(...))
}

ctt_words <- function(id) {
  shiny::div(class = "ctt-words", shiny::h5(class = "ctt-box-title", "Your result in words"),
             shiny::uiOutput(id))
}

ctt_code_box <- function(id) {
  bslib::accordion(open = FALSE, class = "ctt-code",
    bslib::accordion_panel("Show me the R code", value = id,
      shiny::p(class = "small text-muted",
               "This is the code mirtverse ran for this step. Copy it into RStudio to run it yourself."),
      shiny::uiOutput(id)))
}

ctt_step_head <- function(k, title, lead) {
  n <- length(ctt_steps)
  shiny::div(class = "ctt-step-head",
    shiny::div(class = "ctt-step-badge", sprintf("Step %d of %d", k, n)),
    shiny::div(class = "progress ctt-progress", role = "progressbar",
               shiny::div(class = "progress-bar", style = sprintf("width:%d%%", round(100 * k / n)))),
    shiny::h2(title), shiny::p(class = "lead", lead))
}

ctt_step_nav <- function(k) {
  ids <- names(ctt_steps)
  shiny::div(class = "ctt-step-nav",
    if (k > 1) shiny::actionButton(paste0("back_", ids[k]), paste("Back:", ctt_steps[[k - 1]]),
                                   class = "btn-outline-secondary")
    else shiny::actionButton("back_data", "Back to the welcome page", class = "btn-outline-secondary"),
    if (k < length(ids)) shiny::actionButton(paste0("next_", ids[k]),
                                             paste("Next:", ctt_steps[[k + 1]]), class = "btn-primary"))
}

ctt_step <- function(id, lead, ..., teach = id) {
  k <- match(id, names(ctt_steps))
  bslib::nav_panel(
    title = shiny::span(shiny::span(class = "ctt-num", k), ctt_steps[[id]]), value = id,
    ctt_step_head(k, ctt_steps[[id]], lead),
    bslib::layout_columns(col_widths = bslib::breakpoints(sm = 12, lg = c(4, 8)),
                          ctt_idea_card(teach), shiny::div(...)),
    ctt_step_nav(k))
}

ctt_plot <- function(id, height = "380px") {
  shiny::plotOutput(id, height = height)
}

# UI -----------------------------------------------------------------------

ctt_theme <- function() {
  bslib::bs_theme(
    version = 5, primary = "#2C5F8A", secondary = "#5B6B7F", success = "#2E8B57",
    info = "#3FC1C9", warning = "#F4A63A", danger = "#D1495B",
    bg = "#FFFFFF", fg = "#1E2A3B", "border-radius" = "0.75rem",
    base_font = bslib::font_collection("system-ui", "-apple-system", "Segoe UI", "Roboto",
                                       "Helvetica Neue", "Arial", "sans-serif"))
}

ctt_ui <- function() {
  ex <- ctt_examples()
  ex_choices <- stats::setNames(names(ex), vapply(ex, `[[`, "", "label"))
  welcome <- bslib::nav_panel(
    title = shiny::span(shiny::span(class = "ctt-num ctt-home", "\u2302"), "Welcome"), value = "welcome",
    shiny::div(class = "ctt-hero",
      shiny::img(src = "ctt-www/logo.png", alt = "mirtverse logo", class = "ctt-hero-logo"),
      shiny::div(
        shiny::h1("Welcome! Let's get to know your test."),
        shiny::p(class = "lead",
                 "This app walks you through a complete classical test theory analysis, one step",
                 "at a time. You don't need to know any R: Just click. Every step explains the idea,",
                 "tells you what your result means, and shows the R code that mirtverse ran for you."),
        shiny::div(class = "ctt-hero-buttons",
          shiny::actionButton("start_example", "Start with example data", class = "btn-warning btn-lg"),
          shiny::actionButton("start_own", "Use my own data", class = "btn-outline-light btn-lg")))),
    bslib::layout_columns(col_widths = bslib::breakpoints(sm = 12, md = c(4, 4, 4)), class = "ctt-how",
      shiny::div(class = "ctt-how-card", shiny::div(class = "ctt-how-num", "1"),
                 shiny::h4("Load your data"),
                 shiny::p("Pick an example or upload a file from Excel, SPSS or a CSV. One row per person,",
                          "one column per item.")),
      shiny::div(class = "ctt-how-card", shiny::div(class = "ctt-how-num", "2"),
                 shiny::h4("Walk through the steps"),
                 shiny::p("Explore the answers, check the items, and estimate reliability, validity and",
                          "fairness. The steps on the left keep your place.")),
      shiny::div(class = "ctt-how-card", shiny::div(class = "ctt-how-num", "3"),
                 shiny::h4("Take it with you"),
                 shiny::p("Download a report and an R script of everything you did, then move on to item",
                          "response theory in the mirtverse workbench."))),
    shiny::div(class = "ctt-reassure",
      shiny::strong("Nothing can break."),
      " The app never changes your file. Try things, go back, change your mind: Every number updates",
      " as you go."))

  data_step <- ctt_step("data",
    "Tell the app where your answers are. Start with an example if you just want to look around.",
    ctt_card("1. Choose your data",
      shiny::radioButtons("source", NULL, inline = TRUE,
                          c("An example" = "example", "My own file" = "upload")),
      shiny::conditionalPanel("input.source == 'example'",
        shiny::selectInput("example", NULL, ex_choices, width = "100%")),
      shiny::conditionalPanel("input.source == 'upload'",
        shiny::fileInput("file", NULL, width = "100%", buttonLabel = "Choose a file...",
                         accept = c(".csv", ".tsv", ".txt", ".xlsx", ".xls", ".sav", ".dta", ".rds")),
        shiny::helpText("CSV, Excel, SPSS, Stata or RDS. One row per person, one column per item.")),
      shiny::uiOutput("data_note")),
    ctt_card("2. Tell the app about the columns",
      bslib::layout_columns(col_widths = bslib::breakpoints(sm = 12, md = c(6, 6)),
        shiny::div(
          shiny::selectizeInput("items", "Item columns", choices = NULL, multiple = TRUE, width = "100%"),
          shiny::selectizeInput("criteria", "Criterion columns (optional, for Validity)",
                                choices = NULL, multiple = TRUE, width = "100%"),
          shiny::selectizeInput("groups", "Group columns (optional, for Fairness)",
                                choices = NULL, multiple = TRUE, width = "100%")),
        shiny::div(
          shiny::textInput("key", "Answer key (only for multiple-choice items)", width = "100%",
                           placeholder = "e.g. 1, 4, 5, 2: One correct option per item"),
          shiny::textInput("missing", "Missing-value codes (optional)", width = "100%",
                           placeholder = "e.g. 9, 99"),
          shiny::selectizeInput("reverse", "Reverse-keyed items (optional)", choices = NULL,
                                multiple = TRUE, width = "100%",
                                options = list(placeholder = "The Correlations step can suggest them"))))),
    shiny::uiOutput("data_msg"),
    ctt_card("3. A first look", DT::DTOutput("preview")),
    ctt_code_box("code_data"))

  explore_step <- ctt_step("explore",
    "Look before you compute: How did people answer?",
    shiny::uiOutput("explore_boxes"),
    ctt_card("How people answered each item", shiny::uiOutput("resp_plot_ui")),
    ctt_card("Total scores", ctt_plot("total_plot", "300px")),
    ctt_card("Descriptive statistics", DT::DTOutput("desc_table")),
    ctt_code_box("code_explore"))

  cor_step <- ctt_step("cor", "Do the items go together?", teach = "correlations",
    ctt_card("Correlation heat map",
      shiny::radioButtons("cor_method", "Correlation", inline = TRUE,
                          c("Polychoric or tetrachoric (recommended)" = "auto", "Pearson" = "pearson",
                            "Spearman" = "spearman")),
      shiny::uiOutput("cor_plot_ui")),
    ctt_card("Weakest and strongest pairs",
      shiny::helpText("The item pairs with the lowest and the highest correlations, so you don't have to find them in the heat map by eye."),
      shiny::div(class = "row",
        shiny::div(class = "col-md-6", shiny::strong("Weakest pairs"), DT::DTOutput("cor_low")),
        shiny::div(class = "col-md-6", shiny::strong("Strongest pairs"), DT::DTOutput("cor_high")))),
    shiny::uiOutput("reverse_help"),
    ctt_words("cor_words"),
    ctt_code_box("code_cor"))

  items_step <- ctt_step("items", "Which items work well, and which need a second look?",
    ctt_card("Difficulty and discrimination", ctt_plot("dd_plot", "380px")),
    ctt_card("Item statistics",
      shiny::p(class = "small text-muted",
               "rir = item-rest correlation, rit = item-total correlation, uli = upper-lower index.",
               "Flagged items have an item-rest correlation below .20."),
      DT::DTOutput("item_table")),
    ctt_words("items_words"),
    shiny::uiOutput("distractor_ui"),
    ctt_card("Leave items out",
      shiny::p("Want to see what happens without an item? Pick it here. Every later step then works",
               "without it, and you can put it back at any time."),
      shiny::selectizeInput("leave_out", NULL, choices = NULL, multiple = TRUE, width = "100%",
                            options = list(placeholder = "No items left out"))),
    ctt_code_box("code_items"))

  rel_step <- ctt_step("rel", "How consistent are the scores?", teach = "reliability",
    shiny::uiOutput("rel_boxes"),
    ctt_card("Reliability coefficients", DT::DTOutput("rel_table")),
    ctt_card("Where is a person's true score?",
      shiny::numericInput("band_score", "A total score", value = NA, width = "200px"),
      shiny::uiOutput("band_text")),
    ctt_words("rel_words"),
    ctt_code_box("code_rel"))

  split_step <- ctt_step("split", "Two halves, one test: Split-half reliability and Spearman-Brown.",
    ctt_card("Split the test in two",
      shiny::radioButtons("split_type", NULL, inline = TRUE,
                          c("Odd and even items" = "odd-even", "First and second half" = "first-last",
                            "At random" = "random")),
      shiny::conditionalPanel("input.split_type == 'random'",
        shiny::numericInput("split_seed", "Random seed (same seed, same split)", 2022, width = "250px")),
      shiny::uiOutput("split_text")),
    ctt_card("All the ways to split",
      shiny::p("Every split gives a slightly different answer. Click to try thousands of them."),
      shiny::actionButton("all_splits", "Show me all the splits", class = "btn-outline-primary"),
      shiny::uiOutput("splits_ui")),
    ctt_card("What if the test were shorter or longer?",
      bslib::layout_columns(col_widths = c(6, 6),
        shiny::uiOutput("sb_slider"),
        shiny::numericInput("sb_target", "Target reliability", 0.90, min = 0.1, max = 0.99, step = 0.01)),
      shiny::uiOutput("sb_text"),
      ctt_plot("sb_plot", "320px")),
    ctt_words("split_words"),
    ctt_code_box("code_split"))

  valid_step <- ctt_step("valid", "Do the scores relate to what they should?", teach = "validity",
    shiny::uiOutput("valid_ui"),
    ctt_code_box("code_valid"))

  dif_step <- ctt_step("dif", "Do the items work the same way for different groups?",
    shiny::uiOutput("dif_ui"),
    ctt_code_box("code_dif"))

  report_step <- ctt_step("report", "Take your work with you, and take the next step.",
    shiny::div(class = "ctt-done",
      shiny::h3("Well done!"),
      shiny::p("You have run a complete classical analysis of your test. Here is how to keep it.")),
    bslib::layout_columns(col_widths = bslib::breakpoints(sm = 12, md = c(6, 6)),
      ctt_card("Your report",
        shiny::p("One HTML page with every table, plot and sentence from the steps. Open it in any",
                 "browser, print it or save it as PDF."),
        shiny::downloadButton("dl_report", "Download the report", class = "btn-primary")),
      ctt_card("Your R script",
        shiny::p("The whole analysis as R code. Open it in RStudio and run it line by line with",
                 shiny::tags$kbd("Ctrl"), "+", shiny::tags$kbd("Enter"), "."),
        shiny::downloadButton("dl_script", "Download the R script", class = "btn-outline-primary"))),
    ctt_card("Next: Item response theory",
      shiny::p("When the classical checks look good, the same items are ready for item response",
               "theory (IRT). The mirtverse workbench fits IRT models with the same clicks."),
      shiny::actionButton("to_workbench", "Continue in the IRT workbench", class = "btn-warning"),
      shiny::p(class = "small text-muted mt-2",
               "This app closes and the workbench opens with your scored items.")),
    ctt_code_box("code_all"))

  shiny::tagList(
    shiny::tags$head(shiny::tags$link(rel = "stylesheet", href = "ctt-www/ctt.css"),
                     shiny::tags$title("mirtverse: Classical test theory")),
    bslib::page_fillable(
      theme = ctt_theme(), fillable = FALSE, padding = 0,
      shiny::div(class = "ctt-header",
        shiny::img(src = "ctt-www/logo.png", alt = "", class = "ctt-header-logo"),
        shiny::div(shiny::div(class = "ctt-brand", "mirtverse"),
                   shiny::div(class = "ctt-tagline", "Classical test theory, step by step"))),
      shiny::div(class = "ctt-main",
        bslib::navset_pill_list(id = "step", well = FALSE, widths = c(2, 10), selected = "welcome",
          welcome, data_step, explore_step, cor_step, items_step, rel_step, split_step,
          valid_step, dif_step, report_step)),
      shiny::div(class = "ctt-footer",
        shiny::img(src = "ctt-www/logo.png", alt = ""),
        shiny::span("Made with ", shiny::strong("mirtverse"),
                    sprintf(" %s. Every number in this app comes from mirtverse functions you can run in R.",
                            utils::packageVersion("mirtverse"))))))
}

# Server helpers -----------------------------------------------------------

ctt_nums <- function(s) {
  if (is.null(s) || !length(s) || !nzchar(trimws(s[1]))) return(NULL)
  s <- trimws(s[1])
  v <- suppressWarnings(as.numeric(strsplit(s, "[,;[:space:]]+")[[1]]))
  v[!is.na(v)]
}

ctt_vec <- function(x) {
  if (!length(x)) return("NULL")
  if (is.numeric(x)) return(sprintf("c(%s)", paste(trimws(format(x)), collapse = ", ")))
  code_names(x)
}

ctt_interp_ui <- function(i) {
  if (is.null(i) || !length(i)) return(NULL)
  shiny::tagList(lapply(names(i), function(nm)
    shiny::tagList(shiny::h6(nm), shiny::tags$ul(lapply(i[[nm]], shiny::tags$li)))))
}

ctt_code_ui <- function(lines, id) {
  txt <- paste(lines, collapse = "\n")
  shiny::div(class = "ctt-code-wrap",
    shiny::tags$button(type = "button", class = "btn btn-sm btn-outline-secondary ctt-copy",
                       onclick = sprintf(
                         "navigator.clipboard.writeText(document.getElementById('%s').innerText);this.innerText='Copied!';",
                         id), "Copy"),
    htmltools::HTML(sprintf("<pre id=\"%s\"><code>%s</code></pre>", id, htmltools::htmlEscape(txt))))
}

ctt_value_boxes <- function(...) {
  vals <- list(...)
  boxes <- lapply(vals, function(v)
    shiny::div(class = paste("ctt-stat", v$class), shiny::div(class = "ctt-stat-value", v$value),
               shiny::div(class = "ctt-stat-label", v$label)))
  w <- 12 %/% length(vals)
  do.call(bslib::layout_columns,
          c(list(col_widths = bslib::breakpoints(sm = 6, lg = rep(w, length(vals)))), boxes))
}

ctt_dt <- function(df, digits = 3, page = 10) {
  df <- as.data.frame(df)
  for (p in grep("^p[.]", names(df), value = TRUE)) df[[p]] <- fmt_p(df[[p]])
  lg <- vapply(df, is.logical, logical(1))
  df[lg] <- lapply(df[lg], function(v) ifelse(v, "yes", ""))
  wb_table(df, digits = digits, page = page)
}

# Server -------------------------------------------------------------------

ctt_server <- function(start = NULL) {
  function(input, output, session) {
    ids <- names(ctt_steps)
    ex <- ctt_examples()
    go <- function(id) bslib::nav_select("step", id)

    shiny::observeEvent(input$start_example, {
      shiny::updateRadioButtons(session, "source", selected = "example"); go("data")
    })
    shiny::observeEvent(input$start_own, {
      shiny::updateRadioButtons(session, "source", selected = "upload"); go("data")
    })
    shiny::observeEvent(input$back_data, go("welcome"))
    lapply(seq_along(ids), function(k) {
      if (k < length(ids)) shiny::observeEvent(input[[paste0("next_", ids[k])]], go(ids[k + 1]))
      if (k > 1) shiny::observeEvent(input[[paste0("back_", ids[k])]], go(ids[k - 1]))
    })

    if (!is.null(start)) {
      shiny::updateRadioButtons(session, "source", choices = c("Data from R" = "start",
                                                               "An example" = "example",
                                                               "My own file" = "upload"),
                                selected = "start", inline = TRUE)
    }

    # Data -------------------------------------------------------------
    raw <- shiny::reactive({
      if (identical(input$source, "start")) return(as.data.frame(start))
      if (identical(input$source, "upload")) {
        shiny::req(input$file)
        return(tryCatch(read_any(input$file$datapath, input$file$name),
                        error = function(e) shiny::validate(shiny::need(FALSE, conditionMessage(e)))))
      }
      shiny::req(input$example)
      ex[[input$example]]$data()
    })

    setup <- shiny::reactive({
      d <- raw()
      if (identical(input$source, "example")) {
        e <- ex[[input$example]]
        return(list(items = e$items, criteria = e$criteria, groups = e$groups, key = e$key,
                    missing = e$missing, note = e$note))
      }
      items <- tryCatch(names(ctt_data(d)$items), error = function(e) character())
      num <- names(d)[vapply(d, is.numeric, logical(1))]
      few <- names(d)[vapply(d, function(v) length(unique(stats::na.omit(v))) %in% 2:6, logical(1))]
      list(items = items, criteria = character(), groups = character(), key = "", missing = "",
           note = NULL, crit_choices = setdiff(num, items), group_choices = setdiff(few, items))
    })

    shiny::observeEvent(setup(), {
      s <- setup()
      nm <- names(raw())
      shiny::updateSelectizeInput(session, "items", choices = nm, selected = s$items)
      shiny::updateSelectizeInput(session, "criteria", choices = nm, selected = s$criteria)
      shiny::updateSelectizeInput(session, "groups", choices = nm, selected = s$groups)
      shiny::updateTextInput(session, "key", value = s$key)
      shiny::updateTextInput(session, "missing", value = s$missing)
      shiny::updateSelectizeInput(session, "reverse", choices = s$items, selected = character())
      shiny::updateSelectizeInput(session, "leave_out", choices = s$items, selected = character())
    })
    shiny::observeEvent(input$items, {
      keep <- function(v) intersect(v, input$items)
      shiny::updateSelectizeInput(session, "reverse", choices = input$items, selected = keep(input$reverse))
      shiny::updateSelectizeInput(session, "leave_out", choices = input$items, selected = keep(input$leave_out))
    }, ignoreNULL = FALSE)

    output$data_note <- shiny::renderUI({
      n <- setup()$note
      if (!is.null(n)) shiny::p(class = "small text-muted mb-0", n)
    })

    spec <- shiny::reactive({
      shiny::req(raw(), length(input$items) >= 2)
      items <- setdiff(input$items, input$leave_out)
      key <- ctt_nums(input$key)
      if (!is.null(key)) {
        shiny::validate(shiny::need(length(key) == length(input$items), sprintf(
          "The answer key has %d entries but you picked %d items. Give one correct option per item.",
          length(key), length(input$items))))
        key <- key[match(items, input$items)]
      }
      list(items = items, key = key, missing = ctt_nums(input$missing),
           reverse = intersect(input$reverse, items),
           criteria = setdiff(input$criteria, input$items),
           groups = setdiff(input$groups, input$items))
    })

    x <- shiny::reactive({
      s <- spec()
      shiny::validate(shiny::need(length(s$items) >= 2, "Keep at least two items in the analysis."))
      tryCatch(ctt_data(raw(), items = s$items, key = s$key, missing = s$missing,
                        reverse = if (length(s$reverse)) s$reverse,
                        criteria = s$criteria, groups = s$groups),
               error = function(e) shiny::validate(shiny::need(FALSE, conditionMessage(e))))
    })

    output$data_msg <- shiny::renderUI({
      if (is.null(input$items) || length(input$items) < 2)
        return(shiny::div(class = "alert alert-info",
                          "Pick at least two item columns to get started."))
      d <- x()
      shiny::div(class = "alert alert-success ctt-ready",
        shiny::strong("Your data are ready! "),
        sprintf("%s people and %d %s items%s. Click %s when you are ready.",
                format(d$n, big.mark = ","), ncol(d$items),
                if (d$type == "binary") "right/wrong" else "rating",
                if (!is.null(d$key)) ", scored with your answer key" else "",
                "Next"))
    })
    output$preview <- DT::renderDT(ctt_dt(utils::head(raw(), 200), page = 5))

    code_data <- shiny::reactive({
      s <- spec()
      read <- if (identical(input$source, "upload")) code_read(input$file$name)
              else if (identical(input$source, "start")) "data <- my_data   # your data frame"
              else ex[[input$example]]$code
      args <- c(sprintf("items = %s", code_names(s$items)),
                if (!is.null(s$key)) sprintf("key = %s", ctt_vec(s$key)),
                if (length(s$missing)) sprintf("missing = %s", ctt_vec(s$missing)),
                if (length(s$reverse)) sprintf("reverse = %s", code_names(s$reverse)),
                if (length(s$criteria)) sprintf("criteria = %s", code_names(s$criteria)),
                if (length(s$groups)) sprintf("groups = %s", code_names(s$groups)))
      c("library(mirtverse)", read,
        paste0("x <- ctt_data(data,\n              ", paste(args, collapse = ",\n              "), ")"),
        "x")
    })
    output$code_data <- shiny::renderUI(ctt_code_ui(code_data(), "pre_data"))

    # Explore ----------------------------------------------------------
    desc <- shiny::reactive(ctt_describe(x()))
    output$explore_boxes <- shiny::renderUI({
      d <- x(); tot <- rowSums(d$items)
      ctt_value_boxes(
        list(value = format(d$n, big.mark = ","), label = "people", class = "s1"),
        list(value = ncol(d$items), label = "items", class = "s2"),
        list(value = paste0(fmt(100 * mean(is.na(d$items)), 1), "%"), label = "answers missing", class = "s3"),
        list(value = fmt(mean(tot, na.rm = TRUE), 1), label = "average total score", class = "s4"))
    })
    output$resp_plot_ui <- shiny::renderUI({
      ctt_plot("resp_plot", sprintf("%dpx", 120 + 26 * ncol(x()$items)))
    })
    output$resp_plot <- shiny::renderPlot(gg_responses(desc()), res = 96)
    output$total_plot <- shiny::renderPlot({
      tot <- rowSums(x()$items)
      ggplot2::ggplot(data.frame(total = tot[!is.na(tot)]), ggplot2::aes(total)) +
        ggplot2::geom_histogram(bins = min(30, length(unique(tot))), fill = mv_colours[["primary"]],
                                colour = "white") +
        ggplot2::labs(x = "Total score", y = "Number of people",
                      title = "How total scores are spread out",
                      subtitle = "People with a missing answer have no total score") +
        theme_mirtverse()
    }, res = 96)
    output$desc_table <- DT::renderDT({
      t <- as.data.frame(desc()$items)
      names(t)[names(t) == "variable"] <- "item"
      keep <- intersect(c("item", "n", "mean", "sd", "median", "min", "max", "skew", "kurtosis", "missing"),
                        names(t))
      ctt_dt(t[keep], digits = 2)
    })
    output$code_explore <- shiny::renderUI(ctt_code_ui(c(
      "d <- ctt_describe(x)", "d", "gg_responses(d)", "hist(rowSums(x$items))"), "pre_explore"))

    # Correlations -----------------------------------------------------
    cr <- shiny::reactive(ctt_cor(x(), input$cor_method))
    output$cor_plot_ui <- shiny::renderUI({
      k <- ncol(x()$items)
      ctt_plot("cor_plot", sprintf("%dpx", min(760, max(360, 140 + 30 * k))))
    })
    output$cor_plot <- shiny::renderPlot(gg_cormat(cr(), labels = ncol(x()$items) <= 25), res = 96)
    cor_pairs <- shiny::reactive({
      pr <- as.data.frame(tidy(cr()))
      pr[order(pr$r), , drop = FALSE]
    })
    pair_dt <- function(d) DT::datatable(d, rownames = FALSE,
      options = list(dom = "t", pageLength = 5, ordering = FALSE)) |> DT::formatRound("r", 3)
    output$cor_low <- DT::renderDT(pair_dt(utils::head(cor_pairs(), 5)))
    output$cor_high <- DT::renderDT(pair_dt(utils::head(cor_pairs()[rev(seq_len(nrow(cor_pairs()))), ], 5)))
    # Items split into two sets by the sign of their loading on the first
    # principal component. The data cannot tell which set is worded against
    # the trait, so the learner reads the wording and picks.
    sides <- shiny::reactive({
      m <- cr()$matrix
      if (!nrow(cr()$negative)) return(NULL)
      v <- eigen(m, symmetric = TRUE)$vectors[, 1]
      if (sum(v > 0) < sum(v < 0)) v <- -v
      list(a = colnames(m)[v >= 0], b = colnames(m)[v < 0])
    })
    output$reverse_help <- shiny::renderUI({
      s <- sides()
      if (is.null(s)) {
        if (length(x()$reversed))
          return(shiny::div(class = "alert alert-success",
                            shiny::strong("All positive now. "),
                            "With the reversed items, every item points the same way."))
        return(NULL)
      }
      shiny::div(class = "alert alert-warning ctt-suggest",
        shiny::strong("Some items point the other way. "),
        "The items fall into two sets that correlate negatively with each other:",
        shiny::tags$ul(shiny::tags$li(shiny::strong("Set A: "), paste(s$a, collapse = ", ")),
                       shiny::tags$li(shiny::strong("Set B: "), paste(s$b, collapse = ", "))),
        "The numbers cannot tell which set is worded against the trait: Only the wording can.",
        " Read a few items from each set and reverse the set where agreeing means ",
        shiny::em("less"), " of what the test measures.",
        shiny::div(class = "mt-2 d-flex flex-wrap gap-2",
          shiny::actionButton("rev_a", sprintf("Reverse set A (%d items)", length(s$a)), class = "btn-warning"),
          shiny::actionButton("rev_b", sprintf("Reverse set B (%d items)", length(s$b)), class = "btn-warning")))
    })
    do_rev <- function(items) {
      s <- setdiff(union(input$reverse, items), intersect(input$reverse, items))
      shiny::updateSelectizeInput(session, "reverse", selected = s)
      shiny::showNotification(sprintf("Done! %d items are reversed. Every step now uses the reversed scores.",
                                      length(items)), type = "message")
    }
    shiny::observeEvent(input$rev_a, do_rev(sides()$a))
    shiny::observeEvent(input$rev_b, do_rev(sides()$b))
    output$cor_words <- shiny::renderUI(ctt_interp_ui(interpret(cr())))
    output$code_cor <- shiny::renderUI(ctt_code_ui(c(
      sprintf("r <- ctt_cor(x%s)", if (input$cor_method == "auto") "" else sprintf(", \"%s\"", input$cor_method)),
      "r", "gg_cormat(r)", "interpret(r)",
      "pairs <- tidy(r)                 # one row per item pair",
      "head(pairs[order(pairs$r), ], 5)  # the weakest pairs"), "pre_cor"))

    # Items ------------------------------------------------------------
    it <- shiny::reactive(ctt_items(x()))
    output$dd_plot <- shiny::renderPlot(gg_dd(it()), res = 96)
    output$item_table <- DT::renderDT(ctt_dt(it()$table, page = 20))
    output$items_words <- shiny::renderUI(ctt_interp_ui(interpret(it())))
    output$distractor_ui <- shiny::renderUI({
      if (is.null(it()$distractors)) return(NULL)
      ctt_card("Distractor analysis",
        shiny::selectInput("dis_item", "Item", it()$table$item),
        ctt_plot("dis_plot", "340px"))
    })
    output$dis_plot <- shiny::renderPlot({
      shiny::req(input$dis_item %in% it()$table$item)
      gg_distractors(it(), input$dis_item)
    }, res = 96)
    output$code_items <- shiny::renderUI(ctt_code_ui(c(
      "it <- ctt_items(x)", "it", "gg_dd(it)", "interpret(it)",
      if (!is.null(it()$distractors))
        sprintf("gg_distractors(it, \"%s\")", if (is.null(input$dis_item)) it()$table$item[1] else input$dis_item)),
      "pre_items"))

    # Reliability ------------------------------------------------------
    rel <- shiny::reactive(ctt_reliability(x()))
    shiny::observeEvent(rel(), {
      b <- shiny::isolate(input$band_score)
      if (is.null(b) || is.na(b))
        shiny::updateNumericInput(session, "band_score", value = round(rel()$mean))
    })
    output$rel_boxes <- shiny::renderUI({
      r <- rel()
      ctt_value_boxes(
        list(value = fmt(r$alpha), label = "coefficient alpha", class = "s1"),
        list(value = cap(rel_word(r$alpha)), label = "reliability", class = "s2"),
        list(value = fmt(r$sem), label = "standard error of measurement", class = "s3"))
    })
    output$rel_table <- DT::renderDT(ctt_dt(rel()$table))
    output$band_text <- shiny::renderUI({
      shiny::req(is.finite(input$band_score))
      b <- score_band(rel(), input$band_score)
      shiny::p(class = "ctt-band", sprintf(
        "A person with a total score of %s most likely (95%%) has a true score between %s and %s.",
        fmt(input$band_score, 0), fmt(b$lower, 1), fmt(b$upper, 1)))
    })
    output$rel_words <- shiny::renderUI(ctt_interp_ui(interpret(rel())))
    output$code_rel <- shiny::renderUI(ctt_code_ui(c(
      "rel <- ctt_reliability(x)", "rel", "interpret(rel)",
      sprintf("score_band(rel, %s)", if (is.finite(input$band_score)) input$band_score else 10)), "pre_rel"))

    # Split-half -------------------------------------------------------
    sp <- shiny::reactive({
      seed <- if (input$split_type == "random") input$split_seed
      split_half(x(), input$split_type, seed = seed)
    })
    output$split_text <- shiny::renderUI({
      s <- sp()
      shiny::div(class = "ctt-split",
        ctt_value_boxes(
          list(value = fmt(s$r), label = "correlation of the two halves", class = "s3"),
          list(value = fmt(s$reliability), label = "Spearman-Brown reliability", class = "s1")),
        shiny::p(class = "mt-2", sprintf(
          "The halves correlate %s. Stepped up to the full length with 2r / (1 + r), the reliability is %s. Coefficient alpha is %s.",
          fmt(s$r), fmt(s$reliability), fmt(rel()$alpha))))
    })
    allsp <- shiny::eventReactive(input$all_splits, split_half(x(), "all", seed = 1))
    output$splits_ui <- shiny::renderUI({
      shiny::req(allsp())
      ctt_plot("splits_plot", "300px")
    })
    output$splits_plot <- shiny::renderPlot(gg_splits(allsp()), res = 96)
    output$sb_slider <- shiny::renderUI({
      k <- ncol(x()$items)
      shiny::sliderInput("sb_items", "Number of items", min = 2, max = 3 * k, value = k, step = 1)
    })
    output$sb_text <- shiny::renderUI({
      shiny::req(input$sb_items)
      k <- ncol(x()$items); a <- rel()$alpha
      new <- spearman_brown(a, k = input$sb_items / k)$reliability
      need <- if (is.finite(input$sb_target) && input$sb_target > 0 && input$sb_target < 1)
        spearman_brown(a, target = input$sb_target, items = k)$items
      shiny::p(sprintf("With %d items like the current ones, the predicted reliability is %s (now %s with %d items).%s",
                       input$sb_items, fmt(new), fmt(a), k,
                       if (!is.null(need)) sprintf(" To reach %s you would need about %d items.",
                                                   fmt(input$sb_target), need) else ""))
    })
    output$sb_plot <- shiny::renderPlot({
      k <- ncol(x()$items)
      tg <- if (is.finite(input$sb_target) && input$sb_target > 0 && input$sb_target < 1) input$sb_target
      p <- gg_prophecy(rel()$alpha, k, target = tg)
      if (!is.null(input$sb_items))
        p <- p + ggplot2::geom_vline(xintercept = input$sb_items, colour = "#F4A63A", linewidth = 1)
      p
    }, res = 96)
    output$split_words <- shiny::renderUI(ctt_interp_ui(interpret(sp())))
    output$code_split <- shiny::renderUI(ctt_code_ui(c(
      sprintf("s <- split_half(x, \"%s\"%s)", input$split_type,
              if (input$split_type == "random") sprintf(", seed = %s", input$split_seed) else ""),
      "s", "gg_splits(split_half(x, \"all\", seed = 1))",
      "rel <- ctt_reliability(x)",
      sprintf("spearman_brown(rel$alpha, k = %s / %d)",
              if (is.null(input$sb_items)) ncol(x()$items) else input$sb_items, ncol(x()$items)),
      sprintf("spearman_brown(rel$alpha, target = %s, items = %d)", input$sb_target, ncol(x()$items)),
      sprintf("gg_prophecy(rel$alpha, items = %d, target = %s)", ncol(x()$items), input$sb_target)),
      "pre_split"))

    # Validity ---------------------------------------------------------
    crit_ok <- shiny::reactive({
      cr <- x()$criteria
      names(cr)[vapply(cr, is.numeric, logical(1))]
    })
    output$valid_ui <- shiny::renderUI({
      if (!length(crit_ok()))
        return(shiny::div(class = "alert alert-info",
          shiny::strong("No criterion yet. "),
          "Validity needs another score for the same people, such as a related scale or a grade.",
          " Pick it under ", shiny::em("Criterion columns"), " in the ", shiny::strong("Your data"),
          " step. The Need for Cognition example has three.",
          shiny::div(class = "mt-2", shiny::actionButton("to_data", "Go to Your data",
                                                         class = "btn-outline-primary btn-sm"))))
      shiny::tagList(
        ctt_card("Reliability of each criterion (optional)",
          shiny::p(class = "text-muted small mb-2",
            "Enter the reliability of any criterion to see its corrected correlation. ",
            "Leave a box empty to skip that criterion."),
          do.call(bslib::layout_columns, c(
            list(col_widths = bslib::breakpoints(sm = 12, md = 4)),
            lapply(seq_along(crit_ok()), function(j)
              shiny::numericInput(paste0("rel_crit_", j), crit_ok()[j],
                                  value = rel_default()[j], min = 0.01, max = 1, step = 0.01))))),
        ctt_card("Validity coefficients", DT::DTOutput("valid_table")),
        bslib::layout_columns(col_widths = bslib::breakpoints(sm = 12, lg = c(6, 6)),
          ctt_card("Score and criterion", shiny::selectInput("crit", "Criterion to plot", crit_ok()),
                   ctt_plot("valid_plot", "340px")),
          ctt_card("Item validity index", shiny::uiOutput("ivi_ui"))),
        ctt_words("valid_words"))
    })
    shiny::observeEvent(input$to_data, go("data"))
    shiny::observeEvent(input$to_data2, go("data"))
    # NFC example: Reliabilities of its three criteria, filled in for the student
    rel_default <- shiny::reactive({
      nfc <- identical(input$source, "example") && identical(input$example, "nfc") &&
        identical(crit_ok(), ex$nfc$criteria)
      if (nfc) c(0.791, 0.817, 0.783) else rep(NA_real_, length(crit_ok()))
    })
    # One reliability per criterion; empty or out-of-range boxes are NA (no correction)
    relc <- shiny::reactive({
      v <- vapply(seq_along(crit_ok()), function(j) {
        r <- suppressWarnings(as.numeric(input[[paste0("rel_crit_", j)]]))
        if (length(r) == 1 && !is.na(r) && r > 0 && r <= 1) r else NA_real_
      }, numeric(1))
      if (any(!is.na(v))) v
    })
    vd <- shiny::reactive({
      shiny::req(length(crit_ok()))
      ctt_validity(x(), criteria = crit_ok(), rel_criteria = relc())
    })
    output$valid_table <- DT::renderDT(ctt_dt(vd()$table))
    output$valid_plot <- shiny::renderPlot({
      shiny::req(input$crit %in% crit_ok()); gg_validity(vd(), input$crit)
    }, res = 96)
    output$ivi_ui <- shiny::renderUI(ctt_plot("ivi_plot", sprintf("%dpx", 120 + 22 * ncol(x()$items))))
    output$ivi_plot <- shiny::renderPlot({
      shiny::req(input$crit %in% crit_ok()); gg_validity(vd(), input$crit, type = "ivi")
    }, res = 96)
    output$valid_words <- shiny::renderUI(ctt_interp_ui(interpret(vd())))
    output$code_valid <- shiny::renderUI({
      if (!length(crit_ok())) return(shiny::p("Pick a criterion first."))
      ctt_code_ui(c(
        sprintf("v <- ctt_validity(x%s)", if (!is.null(relc())) sprintf(", rel_criteria = %s", ctt_vec(relc())) else ""),
        "v", sprintf("gg_validity(v, \"%s\")", input$crit),
        sprintf("gg_validity(v, \"%s\", type = \"ivi\")", input$crit), "interpret(v)"), "pre_valid")
    })

    # DIF --------------------------------------------------------------
    grp_ok <- shiny::reactive(names(x()$groups))
    output$dif_ui <- shiny::renderUI({
      if (!length(grp_ok()))
        return(shiny::div(class = "alert alert-info",
          shiny::strong("No groups yet. "),
          "A fairness check compares two groups, such as women and men or two language versions.",
          " Pick a group column under ", shiny::em("Group columns"), " in the ", shiny::strong("Your data"),
          " step. The Need for Cognition example has sex and education.",
          shiny::div(class = "mt-2", shiny::actionButton("to_data2", "Go to Your data",
                                                         class = "btn-outline-primary btn-sm"))))
      methods <- if (x()$type == "binary")
        c("Mantel-Haenszel" = "MH", "Logistic regression" = "logistic") else c("Logistic regression" = "logistic")
      shiny::tagList(
        ctt_card("Set up the comparison",
          bslib::layout_columns(col_widths = bslib::breakpoints(sm = 12, md = c(4, 4, 4)),
            shiny::selectInput("dif_group", "Group column", grp_ok()),
            shiny::uiOutput("dif_levels"),
            shiny::div(shiny::radioButtons("dif_method", "Method", methods),
                       shiny::checkboxInput("dif_purify", "Purify the matching score", FALSE))),
          if (x()$type != "binary")
            shiny::p(class = "small text-muted", "Mantel-Haenszel needs right/wrong items, so rating items",
                     "use logistic regression."),
          shiny::actionButton("run_dif", "Check the items", class = "btn-primary")),
        shiny::uiOutput("dif_out"))
    })
    output$dif_levels <- shiny::renderUI({
      shiny::req(input$dif_group %in% grp_ok())
      lev <- sort(unique(stats::na.omit(as.character(x()$groups[[input$dif_group]]))))
      shiny::validate(shiny::need(length(lev) >= 2, "This column has only one group."))
      n <- table(as.character(x()$groups[[input$dif_group]]))[lev]
      ch <- stats::setNames(lev, sprintf("%s (n = %s)", lev, format(as.integer(n), big.mark = ",")))
      shiny::tagList(
        shiny::selectInput("dif_ref", "Reference group", ch, lev[1]),
        shiny::selectInput("dif_focal", "Focal group", ch, lev[2]),
        if (any(n < 100)) shiny::p(class = "small text-warning",
          "Some groups are small. With fewer than about 100 people, DIF results are not stable."))
    })
    dif_res <- shiny::eventReactive(input$run_dif, {
      shiny::req(input$dif_group, input$dif_ref, input$dif_focal)
      shiny::validate(shiny::need(input$dif_ref != input$dif_focal, "Pick two different groups."))
      g <- as.character(x()$groups[[input$dif_group]])
      g[!g %in% c(input$dif_ref, input$dif_focal)] <- NA
      shiny::withProgress(message = "Checking each item...", {
        tryCatch(ctt_dif(x(), group = g, focal = input$dif_focal, method = input$dif_method,
                         purify = isTRUE(input$dif_purify)),
                 error = function(e) shiny::validate(shiny::need(FALSE, conditionMessage(e))))
      })
    })
    output$dif_out <- shiny::renderUI({
      d <- dif_res()
      shiny::tagList(
        ctt_card(sprintf("Results: %s (focal) compared with %s (reference)", d$focal, d$reference),
                 ctt_plot("dif_plot", sprintf("%dpx", 140 + 22 * nrow(d$table))),
                 DT::DTOutput("dif_table")),
        ctt_card("Look closer at one item",
          shiny::selectInput("dif_item", "Item", d$table$item,
                             d$table$item[which.max(d$table$X2)]),
          ctt_plot("dif_curve", "320px")),
        ctt_words("dif_words"))
    })
    output$dif_plot <- shiny::renderPlot(gg_dif(dif_res()), res = 96)
    output$dif_table <- DT::renderDT(ctt_dt(dif_res()$table))
    output$dif_curve <- shiny::renderPlot({
      shiny::req(input$dif_item)
      gg_dif(dif_res(), type = "curves", which.items = input$dif_item)
    }, res = 96)
    output$dif_words <- shiny::renderUI(ctt_interp_ui(interpret(dif_res())))
    code_dif <- shiny::reactive({
      if (!length(grp_ok()) || is.null(input$dif_group) || is.null(input$dif_focal)) return(NULL)
      lev <- unique(stats::na.omit(as.character(x()$groups[[input$dif_group]])))
      two <- length(lev) == 2
      grp <- if (two) sprintf("\"%s\"", input$dif_group) else "g"
      c(if (!two) sprintf("g <- ifelse(data$%s %%in%% %s, as.character(data$%s), NA)",
                          code_name(input$dif_group), code_names(c(input$dif_ref, input$dif_focal)),
                          code_name(input$dif_group)),
        sprintf("dif <- ctt_dif(x, group = %s, focal = \"%s\", method = \"%s\"%s)", grp, input$dif_focal,
                if (is.null(input$dif_method)) "logistic" else input$dif_method,
                if (isTRUE(input$dif_purify)) ", purify = TRUE" else ""),
        "dif", "gg_dif(dif)", "interpret(dif)")
    })
    output$code_dif <- shiny::renderUI({
      if (is.null(code_dif())) return(shiny::p("Pick a group first."))
      ctt_code_ui(code_dif(), "pre_dif")
    })

    # Report and hand-off ----------------------------------------------
    script <- shiny::reactive({
      c("# Classical test theory analysis, written by the mirtverse CTT app",
        sprintf("# %s", format(Sys.Date(), "%B %d, %Y")), "",
        "# 1. Data", code_data(), "",
        "# 2. Explore", "d <- ctt_describe(x)", "d", "gg_responses(d)", "",
        "# 3. Correlations", "r <- ctt_cor(x)", "gg_cormat(r)", "interpret(r)", "",
        "# 4. Item analysis", "it <- ctt_items(x)", "it", "gg_dd(it)", "interpret(it)", "",
        "# 5. Reliability", "rel <- ctt_reliability(x)", "rel", "interpret(rel)", "",
        "# 6. Split-half and Spearman-Brown", "split_half(x)", "gg_splits(split_half(x, \"all\", seed = 1))",
        sprintf("gg_prophecy(rel$alpha, items = %d, target = 0.90)", ncol(x()$items)), "",
        if (length(crit_ok())) c("# 7. Validity",
          sprintf("v <- ctt_validity(x%s)", if (!is.null(relc())) sprintf(", rel_criteria = %s", ctt_vec(relc())) else ""),
          "v", "gg_validity(v)", "interpret(v)", ""),
        if (!is.null(code_dif())) c("# 8. Fairness (DIF)", code_dif(), ""),
        "# 9. Report", "ctt_report(x)", "",
        "# Next: IRT", "launch_workbench(x$items)")
    })
    output$code_all <- shiny::renderUI(ctt_code_ui(script(), "pre_all"))
    output$dl_script <- shiny::downloadHandler(
      filename = function() "ctt-analysis.R",
      content = function(file) writeLines(script(), file))
    output$dl_report <- shiny::downloadHandler(
      filename = function() "ctt-report.html",
      content = function(file) {
        shiny::withProgress(message = "Writing your report...", {
          dif <- tryCatch(dif_res(), error = function(e) NULL)
          ctt_report(x(), file, rel_criteria = relc(), dif = dif, code = script(), open = FALSE)
        })
      })
    shiny::observeEvent(input$to_workbench, {
      shiny::showModal(shiny::modalDialog(title = "On your way to IRT",
        "The workbench is opening with your scored items. You can close this tab.",
        footer = NULL, easyClose = FALSE))
      shiny::stopApp(list(workbench = TRUE, data = x()$items))
    })
  }
}
