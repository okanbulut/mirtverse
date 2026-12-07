#' Launch the mirtverse workbench
#'
#' Opens a point-and-click application for a complete IRT analysis: Load and
#' score data, explore items, let mirtverse pick a model or choose one
#' yourself, read the plain-language interpretation, inspect item health
#' cards and graphics, score examinees (with the empirical reliability of the
#' chosen scores), analyse response times, and download an HTML report. The
#' Pipeline tab runs the data through the assessment pipeline's intake and
#' calibration checks (or loads a pipeline saved from R), shows the stage
#' tracker, lets you record decisions about flags and simulates an adaptive
#' test from the calibrated items ([simulate_cat()], which needs mirtCAT).
#' The Knowledge graph tab draws and checks a graph of concepts, prerequisites
#' and items (an example or an uploaded Q-matrix) and fits the confirmatory
#' model it implies to the data. The Agents tab starts an agent crew
#' ([run_crew()]) that drafts a blueprint, writes and checks items and
#' prepares human review, and shows each checkpoint so you can approve,
#' reject items or stop the crew. The Standard setting tab runs Angoff,
#' modified Angoff, Yes/No or Bookmark rounds on the pipeline
#' ([set_standards()]): Download a blank rating sheet, upload the panel's
#' ratings, and see the panel's cuts, item feedback and impact. Every step is written into an R script you can download,
#' so the analysis is reproducible and a good way to learn the R code.
#'
#' @param data optional data frame of item responses to start with.
#' @param pipeline optional pipeline from [mv_pipeline()] to open in the
#'   Pipeline and Agents tabs, for example one waiting at a crew checkpoint.
#' @param ... passed to [shiny::runApp()] (e.g. `launch.browser`, `port`).
#' @return Runs the app; returns nothing useful.
#' @examples
#' if (interactive()) {
#'   launch_workbench()
#'   launch_workbench(expand.table(LSAT7))
#' }
#' @export
launch_workbench <- function(data = NULL, pipeline = NULL, ...) {
  shiny::runApp(workbench_app(data, pipeline), ...)
}

#' @rdname launch_workbench
#' @export
workbench_app <- function(data = NULL, pipeline = NULL) {
  if (!is.null(pipeline)) check_pipeline(pipeline)
  shiny::shinyApp(workbench_ui(), workbench_server(data, pipeline))
}

example_datasets <- function() {
  list(
    "LSAT7 (5 dichotomous items, N = 1000)" = list(
      data = function() mirt::expand.table(mirt::LSAT7),
      code = "data <- expand.table(LSAT7)"),
    "Science (4 polytomous items, N = 392)" = list(
      data = function() mirt::Science, code = "data <- Science"),
    "SAT12 (32 multiple-choice items, scored)" = list(
      data = function() as.data.frame(mirt::key2binary(mirt::SAT12, key = sat12_key())),
      code = sprintf("data <- key2binary(SAT12, key = c(%s))", paste(sat12_key(), collapse = ","))),
    "Fraction subtraction (20 items, N = 536)" = list(
      data = function() mirtverse::fraction_subtraction, code = "data <- fraction_subtraction"),
    "Simulated with response times (20 items, N = 1000)" = list(
      data = function() sim_rt(N = 1000, J = 20, rapid = 0.08, seed = 2026)$responses,
      code = "sim <- sim_rt(N = 1000, J = 20, rapid = 0.08, seed = 2026)\ndata <- sim$responses",
      rt = function() sim_rt(N = 1000, J = 20, rapid = 0.08, seed = 2026)$rt)
  )
}

sat12_key <- function() c(1, 4, 5, 2, 3, 1, 2, 1, 3, 1, 2, 4, 2, 1, 5, 3, 4, 4, 1, 4, 3, 3,
                          4, 1, 3, 5, 1, 3, 1, 5, 4, 5)

read_any <- function(path, name) {
  ext <- tolower(tools::file_ext(name))
  switch(ext,
         csv = utils::read.csv(path, check.names = FALSE),
         tsv = , txt = utils::read.delim(path, check.names = FALSE),
         xlsx = , xls = {
           if (!requireNamespace("readxl", quietly = TRUE))
             stop("Install the readxl package to read Excel files.")
           as.data.frame(readxl::read_excel(path))
         },
         sav = , dta = , sas7bdat = {
           if (!requireNamespace("haven", quietly = TRUE))
             stop("Install the haven package to read SPSS, Stata or SAS files.")
           fn <- switch(ext, sav = haven::read_sav, dta = haven::read_dta,
                        sas7bdat = haven::read_sas)
           as.data.frame(haven::zap_labels(fn(path)))
         },
         rds = as.data.frame(readRDS(path)),
         stop("Unsupported file type: ", ext))
}

read_code <- function(name) code_read(name, "data")

wb_table <- function(df, digits = 3, page = 10) {
  df <- as.data.frame(df)
  num <- vapply(df, is.numeric, logical(1))
  df[num] <- lapply(df[num], function(v) round(v, digits))
  DT::datatable(df, rownames = FALSE, filter = "none",
                options = list(pageLength = page, scrollX = TRUE, dom = "tip"))
}

workbench_ui <- function() {
  b <- bslib::bs_theme(version = 5, primary = "#2C5F8A", secondary = "#D1495B",
                       base_font = bslib::font_collection("system-ui", "-apple-system",
                                                          "Segoe UI", "Roboto", "sans-serif"))
  card <- function(title, ...) bslib::card(bslib::card_header(title), bslib::card_body(...))
  bslib::page_navbar(
    title = "mirtverse workbench", theme = b, id = "nav", fillable = FALSE,
    bslib::nav_panel("1. Data", bslib::layout_sidebar(
      sidebar = bslib::sidebar(width = 330,
        shiny::radioButtons("source", "Data source", c("Example data" = "example",
                                                       "Upload a file" = "upload")),
        shiny::conditionalPanel("input.source == 'example'",
          shiny::selectInput("example", NULL, names(example_datasets()))),
        shiny::conditionalPanel("input.source == 'upload'",
          shiny::fileInput("file", NULL, accept = c(".csv", ".tsv", ".txt", ".xlsx",
                                                    ".xls", ".sav", ".dta", ".rds")),
          shiny::helpText("CSV, Excel, SPSS, Stata or RDS. One row per person, one column per item.")),
        shiny::selectizeInput("items", "Item columns", choices = NULL, multiple = TRUE),
        shiny::textInput("key", "Answer key (optional)",
                         placeholder = "e.g. 1,4,5,2 - scores multiple-choice items as 0/1"),
        shiny::textInput("missing", "Missing-value codes (optional)", placeholder = "e.g. 9,99")),
      card("Data preview", shiny::uiOutput("data_msg"), DT::DTOutput("preview")))),
    bslib::nav_panel("2. Explore",
      bslib::layout_columns(col_widths = c(5, 7),
        card("Test summary", shiny::tableOutput("overall"),
             shiny::plotOutput("sum_hist", height = 260)),
        card("Classical item statistics", DT::DTOutput("itemstats")))),
    bslib::nav_panel("3. Model", bslib::layout_sidebar(
      sidebar = bslib::sidebar(width = 330,
        shiny::radioButtons("mode", "How should the model be chosen?",
                            c("Compare models and recommend one" = "auto",
                              "I will choose" = "manual")),
        shiny::conditionalPanel("input.mode == 'auto'",
          shiny::checkboxInput("try2", "Also try a two-factor model", FALSE),
          shiny::selectInput("criterion", "Rank models by", c("BIC", "AIC", "SABIC"))),
        shiny::conditionalPanel("input.mode == 'manual'",
          shiny::selectInput("itemtype", "Item type",
                             c("Rasch", "2PL", "3PL", "4PL", "graded", "gpcm", "rsm", "nominal")),
          shiny::numericInput("nfact", "Number of dimensions", 1, min = 1, max = 5)),
        shiny::actionButton("fit", "Fit model", class = "btn-primary w-100")),
      shiny::uiOutput("fit_msg"),
      card("Model summary", shiny::tableOutput("glance")),
      shiny::conditionalPanel("input.mode == 'auto'",
        card("Model comparison", shiny::uiOutput("sel_text"),
             shiny::plotOutput("sel_plot", height = 240), DT::DTOutput("sel_table"))))),
    bslib::nav_panel("4. Results", bslib::navset_card_underline(
      bslib::nav_panel("Interpretation", shiny::uiOutput("interp")),
      bslib::nav_panel("Items", DT::DTOutput("item_tab")),
      bslib::nav_panel("Parameters", DT::DTOutput("pars")),
      bslib::nav_panel("Graphics",
        shiny::selectInput("plot_type", NULL, width = 300,
          c("Item characteristic curves" = "trace", "Expected scores" = "expected",
            "Test information" = "info", "Item information" = "iteminfo",
            "Standard error" = "se", "Wright map" = "wright", "Item fit" = "itemfit",
            "Local dependence (Q3)" = "q3", "Score distribution" = "scores")),
        shiny::plotOutput("plot", height = 560)),
      bslib::nav_panel("Item health cards",
        shiny::selectInput("card_item", NULL, choices = NULL, width = 300),
        shiny::plotOutput("card", height = 600)))),
    bslib::nav_panel("5. Scores",
      card("Person scores",
           shiny::selectInput("score_method", "Scoring method", width = 300,
                              c("EAP", "MAP", "ML", "WLE")),
           shiny::uiOutput("score_rel"),
           shiny::downloadButton("dl_scores", "Download scores (CSV)"),
           DT::DTOutput("scores")),
      card("Sum score conversion table", DT::DTOutput("conv"))),
    bslib::nav_panel("6. Response times", bslib::layout_sidebar(
      sidebar = bslib::sidebar(width = 330,
        shiny::helpText("Upload response times with the same rows and item columns as the responses. The simulated example data come with response times."),
        shiny::fileInput("rt_file", "Response-time file",
                         accept = c(".csv", ".tsv", ".txt", ".xlsx", ".xls", ".sav", ".dta", ".rds")),
        shiny::radioButtons("rt_flag", "Rapid-guessing rule",
                            c("Residual (person-specific)" = "residual",
                              "10% of mean item time (NT10)" = "nt10",
                              "15% of mean item time (NT15)" = "nt15",
                              "20% of mean item time (NT20)" = "nt20")),
        shiny::actionButton("fit_rt", "Fit response-time model", class = "btn-primary w-100")),
      shiny::uiOutput("rt_msg"),
      bslib::layout_columns(col_widths = c(6, 6),
        card("Interpretation", shiny::uiOutput("rt_interp")),
        card("Plots", shiny::selectInput("rt_plot_type", NULL,
                                         c("Item parameters" = "items", "Ability vs. speed" = "persons",
                                           "Rapid responding by item" = "rapid",
                                           "Response time effort" = "rte")),
             shiny::plotOutput("rt_plot", height = 360))),
      card("Item response-time parameters", DT::DTOutput("rt_items")))),
    bslib::nav_panel("7. Report & code",
      bslib::layout_columns(col_widths = c(4, 8),
        card("Downloads",
             shiny::textInput("rep_title", "Report title", "IRT analysis report"),
             shiny::textInput("rep_author", "Author", ""),
             shiny::checkboxInput("rep_cards", "Include item health cards", TRUE),
             shiny::downloadButton("dl_report", "Download HTML report", class = "btn-primary"),
             shiny::tags$hr(),
             shiny::downloadButton("dl_code", "Download R script")),
        card("Reproducible R code", shiny::verbatimTextOutput("code")))),
    bslib::nav_panel("8. Pipeline", bslib::layout_sidebar(
      sidebar = bslib::sidebar(width = 330,
        shiny::helpText("Run the data from the Data tab through the assessment pipeline's intake and calibration checks, or load a pipeline saved from R with saveRDS()."),
        shiny::textInput("pipe_title", "Pipeline title", "Assessment pipeline"),
        shiny::selectInput("pipe_model", "Item type", c("auto", "Rasch", "2PL", "3PL", "graded", "gpcm")),
        shiny::checkboxInput("pipe_strict", "Strict: open flags stop the next stage", FALSE),
        shiny::actionButton("pipe_run", "Run intake and calibration", class = "btn-primary w-100"),
        shiny::tags$hr(),
        shiny::fileInput("pipe_file", "Load a saved pipeline (.rds)", accept = ".rds"),
        shiny::tags$hr(),
        shiny::downloadButton("dl_pipe", "Download pipeline (.rds)"),
        shiny::downloadButton("dl_pipe_report", "Download pipeline report")),
      shiny::uiOutput("pipe_msg"),
      card("Stages", shiny::uiOutput("pipe_stages")),
      card("Flags",
           shiny::checkboxInput("pipe_all", "Show decided flags too", FALSE),
           DT::DTOutput("pipe_flags"),
           shiny::helpText("Select flags in the table, write a note, then record a decision. Block flags need Override with a reason; Drop items removes the flagged items, then press Recalibrate."),
           shiny::textInput("pipe_note", "Note", width = "100%"),
           shiny::div(class = "d-flex gap-2 flex-wrap",
             shiny::actionButton("pipe_ack", "Acknowledge"),
             shiny::actionButton("pipe_override", "Override"),
             shiny::actionButton("pipe_drop", "Drop items"),
             shiny::actionButton("pipe_recal", "Recalibrate", class = "btn-primary"))),
      card("Adaptive test (CAT)",
           shiny::helpText("Simulate an adaptive test from the calibrated items: Each simulated person gets the most informative item for their current score, until the standard error is small enough or the item limit is reached. Needs the mirtCAT package."),
           shiny::div(class = "d-flex gap-3 flex-wrap align-items-end",
             shiny::numericInput("cat_n", "Simulated people", 500, min = 50, max = 5000, step = 50, width = 150),
             shiny::numericInput("cat_max", "Most items", 20, min = 2, max = 200, step = 1, width = 120),
             shiny::numericInput("cat_sem", "Stop at standard error", 0.4, min = 0.1, max = 1, step = 0.05, width = 170),
             shiny::numericInput("cat_seed", "Seed", 1, min = 1, step = 1, width = 100),
             shiny::actionButton("cat_run", "Simulate CAT", class = "btn-primary")),
           shiny::uiOutput("cat_summary"),
           DT::DTOutput("cat_exposure")),
      card("Pipeline code", shiny::verbatimTextOutput("pipe_code")))),
    bslib::nav_panel("9. Knowledge graph", bslib::layout_sidebar(
      sidebar = bslib::sidebar(width = 330,
        shiny::helpText("Describe what the test measures as a graph of concepts, prerequisites and items, check it, and fit the confirmatory model it implies to the data from the Data tab."),
        shiny::radioButtons("kg_source", "Graph", c(
          "Fraction subtraction (Tatsuoka)" = "fs", "Grade 5 fractions (simulated)" = "fr",
          "Upload a Q-matrix" = "upload")),
        shiny::conditionalPanel("input.kg_source == 'upload'",
          shiny::fileInput("kg_q", "Q-matrix (.csv): A column of item names, then one 0/1 column per concept",
                           accept = c(".csv", ".tsv", ".txt", ".xlsx")),
          shiny::fileInput("kg_pre", "Optional prerequisites (.csv): Columns from and to",
                           accept = c(".csv", ".tsv", ".txt", ".xlsx"))),
        shiny::checkboxInput("kg_show_items", "Show items in the plot", TRUE),
        shiny::tags$hr(),
        shiny::selectizeInput("kg_concepts", "Concepts to model", choices = NULL, multiple = TRUE),
        shiny::helpText("Each concept becomes a factor. More than three concepts can take many minutes to fit."),
        shiny::selectInput("kg_structure", "Factor correlations", c(
          "All concepts correlate" = "correlated", "Only linked concepts correlate" = "graph",
          "None" = "orthogonal")),
        shiny::actionButton("kg_fit", "Fit the model", class = "btn-primary w-100")),
      card("The graph", shiny::plotOutput("kg_plot", height = "620px")),
      card("Checks", shiny::uiOutput("kg_summary"), DT::DTOutput("kg_check")),
      card("Model", shiny::uiOutput("kg_fit_msg"), DT::DTOutput("kg_fit_tab"),
           shiny::verbatimTextOutput("kg_fcor")),
      card("Knowledge graph code", shiny::verbatimTextOutput("kg_code")))),
    wb_crew_ui(card),
    wb_std_ui(card),
    bslib::nav_spacer(),
    bslib::nav_item(shiny::tags$a("mirt docs", href = "https://philchalmers.github.io/mirt/",
                                  target = "_blank"))
  )
}

workbench_server <- function(init_data = NULL, init_pipeline = NULL) {
  function(input, output, session) {
    rv <- shiny::reactiveValues(model = NULL, sel = NULL, rt = NULL, rt_data = NULL,
                                fit_code = NULL, rt_code = NULL, error = NULL,
                                pipe = init_pipeline, pipe_msg = NULL, pipe_data_code = NULL,
                                kg_fit = NULL, crew_msg = NULL, std_msg = NULL)
    wb_crew_server(input, output, session, rv)
    wb_std_server(input, output, session, rv)

    raw <- shiny::reactive({
      if (!is.null(init_data) && input$source == "example") {
        return(list(data = as.data.frame(init_data), code = "# data supplied to launch_workbench()"))
      }
      if (input$source == "upload") {
        shiny::req(input$file)
        d <- tryCatch(read_any(input$file$datapath, input$file$name),
                      error = function(e) structure(list(msg = conditionMessage(e)), class = "wb_error"))
        if (inherits(d, "wb_error")) return(list(data = NULL, code = NULL, error = d$msg))
        return(list(data = d, code = read_code(input$file$name)))
      }
      ex <- example_datasets()[[input$example]]
      list(data = ex$data(), code = ex$code, rt = if (!is.null(ex$rt)) ex$rt())
    })

    if (!is.null(init_data)) {
      shiny::updateRadioButtons(session, "source", choices = c(
        "Data supplied to launch_workbench()" = "example", "Upload a file" = "upload"))
    }

    shiny::observeEvent(raw(), {
      d <- raw()$data
      if (is.null(d)) return()
      num <- names(d)[vapply(d, function(v) is.numeric(v) || is.integer(v), logical(1))]
      shiny::updateSelectizeInput(session, "items", choices = names(d), selected = num)
      rv$model <- NULL; rv$sel <- NULL; rv$rt <- NULL
      rv$rt_data <- raw()$rt
    })

    resp <- shiny::reactive({
      r <- raw()
      shiny::validate(shiny::need(is.null(r$error), r$error))
      d <- r$data
      shiny::req(d, input$items)
      items <- intersect(input$items, names(d))
      shiny::validate(shiny::need(length(items) >= 3, "Select at least three item columns."))
      x <- d[, items, drop = FALSE]
      code <- c(r$code, if (!setequal(items, names(d)))
        sprintf("data <- data[, c(%s)]", paste(sprintf("\"%s\"", items), collapse = ", ")))
      miss <- parse_num_list(input$missing)
      if (length(miss)) {
        x[] <- lapply(x, function(v) replace(v, v %in% miss, NA))
        code <- c(code, code_missing("data", miss))
      }
      key <- parse_num_list(input$key)
      if (length(key)) {
        shiny::validate(shiny::need(length(key) == ncol(x),
          sprintf("The key has %d entries but %d items are selected.", length(key), ncol(x))))
        x <- as.data.frame(mirt::key2binary(x, key))
        code <- c(code, code_key("data", key))
      }
      bad <- vapply(x, function(v) length(unique(stats::na.omit(v))) < 2, logical(1))
      if (any(bad)) {
        x <- x[, !bad, drop = FALSE]
        code <- c(code, sprintf("data <- data[, !names(data) %%in%% c(%s)]  # no variance",
                                paste(sprintf("\"%s\"", names(bad)[bad]), collapse = ", ")))
      }
      list(data = x, code = code, dropped = names(bad)[bad])
    })

    output$data_msg <- shiny::renderUI({
      r <- resp()
      msg <- sprintf("%d respondents, %d items.", nrow(r$data), ncol(r$data))
      if (length(r$dropped))
        msg <- paste(msg, "Dropped (no variance):", paste(r$dropped, collapse = ", "))
      shiny::tags$p(class = "text-muted", msg)
    })
    output$preview <- DT::renderDT(wb_table(utils::head(resp()$data, 200)))

    ist <- shiny::reactive(mirt::itemstats(resp()$data))
    output$overall <- shiny::renderTable({
      o <- ist()$overall
      # mirt renamed these columns (mean.total -> mean_total.score), so match either
      pick <- function(pat) o[[grep(pat, names(o))[1]]]
      data.frame(Statistic = c("Respondents", "Mean total score", "SD total score",
                               "Cronbach's alpha", "SEM"),
                 Value = as.character(c(o$N, round(pick("^mean"), 2), round(pick("^sd"), 2),
                                        round(o$alpha, 3), round(o$SEM.alpha, 3))))
    })
    output$sum_hist <- shiny::renderPlot({
      tot <- rowSums(resp()$data, na.rm = TRUE)
      ggplot2::ggplot(data.frame(score = tot), ggplot2::aes(score)) +
        ggplot2::geom_bar(fill = mv_colours[["primary"]]) +
        ggplot2::labs(x = "Total score", y = "Respondents") + theme_mirtverse()
    })
    output$itemstats <- DT::renderDT({
      s <- ist()$itemstats
      wb_table(cbind(item = rownames(s), s))
    })

    shiny::observeEvent(input$fit, {
      d <- resp()$data
      rv$error <- NULL
      shiny::withProgress(message = "Fitting...", value = 0.3, {
        res <- tryCatch({
          if (input$mode == "auto") {
            dims <- if (isTRUE(input$try2)) 1:2 else 1
            sel <- select_model(d, dims = dims, criterion = input$criterion, verbose = FALSE)
            rv$sel <- sel; rv$model <- sel$best
            rv$fit_code <- code_select_model("data", dims, input$criterion)
          } else {
            mod <- mirt::mirt(d, input$nfact, itemtype = input$itemtype, verbose = FALSE)
            rv$sel <- NULL; rv$model <- mod
            rv$fit_code <- code_mirt("data", input$nfact, input$itemtype)
          }
          TRUE
        }, error = function(e) conditionMessage(e))
        if (!isTRUE(res)) { rv$error <- res; rv$model <- NULL }
        rv$rt <- NULL
      })
      if (!is.null(rv$model))
        shiny::updateSelectInput(session, "card_item",
                                 choices = mirt::extract.mirt(rv$model, "itemnames"))
    })

    model <- shiny::reactive({
      shiny::validate(shiny::need(is.null(rv$error), paste("The model could not be fitted:", rv$error)))
      shiny::validate(shiny::need(rv$model, "Fit a model on the Model tab first."))
      rv$model
    })
    unidim <- shiny::reactive(mirt::extract.mirt(model(), "nfact") == 1L)

    output$fit_msg <- shiny::renderUI({
      if (!is.null(rv$error)) return(shiny::div(class = "alert alert-danger", rv$error))
      if (is.null(rv$model)) return(shiny::div(class = "alert alert-info",
                                               "Choose how to pick the model, then press Fit model."))
      conv <- isTRUE(mirt::extract.mirt(rv$model, "converged"))
      shiny::div(class = if (conv) "alert alert-success" else "alert alert-warning",
                 if (conv) "Model fitted and converged. Continue to Results."
                 else "The model did not converge; interpret with care.")
    })
    output$glance <- shiny::renderTable({
      g <- as.data.frame(glance(model()))
      data.frame(Statistic = names(g), Value = vapply(g, function(v) format_cell(v[[1]]), ""))
    })
    output$sel_text <- shiny::renderUI({
      shiny::req(rv$sel)
      shiny::tags$p(paste(rv$sel$explanation, collapse = " "))
    })
    output$sel_plot <- shiny::renderPlot({ shiny::req(rv$sel); autoplot(rv$sel) })
    output$sel_table <- DT::renderDT({
      shiny::req(rv$sel)
      wb_table(rv$sel$table[, c("model", "npar", "logLik", "AIC", "BIC", "SABIC", "RMSEA", "CFI", "delta")])
    })

    output$interp <- shiny::renderUI(interp_html(interpret(model())))
    output$item_tab <- DT::renderDT(wb_table(item_table(model())))
    output$pars <- DT::renderDT(wb_table(tidy(model())))
    output$plot <- shiny::renderPlot({
      shiny::validate(shiny::need(unidim() || input$plot_type %in% c("itemfit", "q3", "scores"),
                                  "This plot needs a unidimensional model."))
      autoplot(model(), input$plot_type)
    })
    output$card <- shiny::renderPlot({
      shiny::validate(shiny::need(unidim(), "Item health cards need a unidimensional model."))
      shiny::req(input$card_item)
      item_card(model(), input$card_item)
    })

    scores <- shiny::reactive(augment(model(), data = data.frame(row = seq_len(nrow(resp()$data))),
                                      method = input$score_method))
    output$scores <- DT::renderDT(wb_table(scores()))
    output$score_rel <- shiny::renderUI({
      shiny::validate(shiny::need(unidim(), "Available for unidimensional models."))
      r <- wb_score_rel(model(), input$score_method)
      shiny::div(class = "alert alert-info py-2",
        shiny::strong(sprintf("Empirical reliability of the %s scores: %s. ", input$score_method,
                              if (is.na(r$empirical)) "not available" else sprintf("%.2f", r$empirical))),
        sprintf("Marginal reliability of the model: %s.",
                if (is.na(r$marginal)) "not available" else sprintf("%.2f", r$marginal)),
        if (r$dropped > 0) sprintf(" %d people with an infinite standard error (all right or all wrong) are left out.", r$dropped),
        shiny::br(),
        shiny::tags$small("Empirical reliability uses the scores and their standard errors; marginal reliability comes from the model alone. They are usually close."))
    })
    output$dl_scores <- shiny::downloadHandler(
      filename = function() "mirtverse-scores.csv",
      content = function(file) utils::write.csv(scores(), file, row.names = FALSE))
    output$conv <- DT::renderDT({
      shiny::validate(shiny::need(unidim(), "Available for unidimensional models."))
      conv <- mirt::fscores(model(), method = "EAPsum", full.scores = FALSE, verbose = FALSE)
      wb_table(as.data.frame(conv))
    })

    shiny::observeEvent(input$rt_file, {
      rv$rt_data <- tryCatch(read_any(input$rt_file$datapath, input$rt_file$name),
                             error = function(e) NULL)
    })
    shiny::observeEvent(input$fit_rt, {
      shiny::req(model())
      rv$rt <- NULL
      rt <- rv$rt_data
      if (is.null(rt)) { rv$rt <- "Upload a response-time file first."; return() }
      items <- mirt::extract.mirt(model(), "itemnames")
      if (!all(items %in% names(rt))) {
        rv$rt <- "The response-time file must contain the same item columns as the responses."
        return()
      }
      shiny::withProgress(message = "Fitting response-time model...", value = 0.4, {
        rv$rt <- tryCatch(fit_rt(model(), rt[, items], flag_method = input$rt_flag),
                          error = function(e) conditionMessage(e))
      })
      rv$rt_code <- c(if (!is.null(input$rt_file)) sub("^data <-", "rt <-", read_code(input$rt_file$name))
                      else "rt <- sim$rt",
                      sprintf("rt_fit <- fit_rt(mod, rt[, extract.mirt(mod, \"itemnames\")]%s)",
                              if (input$rt_flag != "residual") sprintf(", flag_method = \"%s\"", input$rt_flag) else ""),
                      "interpret(rt_fit)")
    })
    rt_fit <- shiny::reactive({
      shiny::validate(shiny::need(!is.null(rv$rt), "Fit the response-time model to see results."))
      shiny::validate(shiny::need(inherits(rv$rt, "mv_rt"), rv$rt))
      rv$rt
    })
    output$rt_msg <- shiny::renderUI({
      if (is.character(rv$rt)) shiny::div(class = "alert alert-danger", rv$rt)
    })
    output$rt_interp <- shiny::renderUI(interp_html(interpret(rt_fit())))
    output$rt_plot <- shiny::renderPlot(autoplot(rt_fit(), input$rt_plot_type))
    output$rt_items <- DT::renderDT(wb_table(rt_fit()$items))

    # Pipeline tab: every step runs through pipe_step() so warnings and
    # errors are shown in the app and the pipeline keeps its own code.
    pipe_step <- function(expr, data = NULL) {
      res <- wb_pipe_eval(expr, list(p = rv$pipe, data = data))
      if (inherits(res$value, "mv_pipeline")) rv$pipe <- res$value
      rv$pipe_msg <- list(error = res$error, warnings = res$warnings)
      is.null(res$error)
    }
    shiny::observeEvent(input$pipe_run, {
      r <- resp()
      rv$pipe <- NULL
      rv$pipe_data_code <- r$code
      shiny::withProgress(message = "Running the pipeline...", value = 0.4, {
        ok <- pipe_step(bquote(mv_pipeline(.(input$pipe_title), strict = .(isTRUE(input$pipe_strict)),
                                           verbose = FALSE)))
        ok <- ok && pipe_step(quote(add_responses(p, data)), r$data)
        if (ok) pipe_step(bquote(calibrate(p, model = .(input$pipe_model))))
      })
    })
    shiny::observeEvent(input$pipe_file, {
      p <- tryCatch(readRDS(input$pipe_file$datapath), error = function(e) NULL)
      if (!inherits(p, "mv_pipeline")) {
        rv$pipe_msg <- list(error = "The file does not hold a pipeline from mv_pipeline().")
        return()
      }
      rv$pipe <- p
      rv$pipe_data_code <- NULL
      rv$pipe_msg <- list(info = sprintf("Loaded \"%s\".", p$title))
    })
    shiny::observeEvent(input$cat_run, {
      if (is.null(rv$pipe) || is.null(rv$pipe$model)) {
        rv$pipe_msg <- list(error = "Run intake and calibration first: The CAT needs calibrated items.")
        return()
      }
      if (!requireNamespace("mirtCAT", quietly = TRUE)) {
        rv$pipe_msg <- list(error = "The CAT simulation needs the mirtCAT package: Run install.packages(\"mirtCAT\") in R, then restart the workbench.")
        return()
      }
      shiny::withProgress(message = "Simulating the adaptive test...", value = 0.5,
        pipe_step(bquote(simulate_cat(p, n = .(as.integer(input$cat_n)), max_items = .(as.integer(input$cat_max)),
                                      min_sem = .(input$cat_sem), seed = .(as.integer(input$cat_seed))))))
    })
    cat_res <- shiny::reactive({
      f <- pipe()$forms
      shiny::validate(shiny::need(!is.null(f) && identical(f$method, "cat"),
                                  "Set the options above and press Simulate CAT."))
      f
    })
    output$cat_summary <- shiny::renderUI({
      s <- cat_res()$summary
      shiny::div(class = "alert alert-info py-2 mt-2",
        shiny::strong(sprintf("%d simulated people took %.1f items on average (out of %d in the bank). ",
                              s$n, s$mean_items, nrow(cat_res()$exposure))),
        sprintf("Mean standard error %.2f; %.0f%% reached the target standard error. ", s$mean_se, 100 * s$reached_sem),
        sprintf("Error against the true scores: bias %.2f, RMSE %.2f. ", s$bias, s$rmse),
        sprintf("The most used item went to %.0f%% of people; %.0f%% of the bank was never used.",
                100 * s$max_exposure, 100 * s$unused))
    })
    output$cat_exposure <- DT::renderDT({
      e <- as.data.frame(cat_res()$exposure)
      wb_table(e[order(-e[[2]]), , drop = FALSE])
    })
    pipe <- shiny::reactive({
      shiny::validate(shiny::need(rv$pipe, "Run intake and calibration, or load a saved pipeline."))
      rv$pipe
    })
    pipe_tab <- shiny::reactive({
      f <- flags(pipe(), status = if (isTRUE(input$pipe_all)) "all" else "open")
      as.data.frame(f[, c("id", "stage", "check", "target", "value", "level", "status", "note")])
    })
    selected_flags <- function() {
      ids <- pipe_tab()$id[input$pipe_flags_rows_selected]
      if (!length(ids)) rv$pipe_msg <- list(error = "Select one or more flags in the table first.")
      ids
    }
    shiny::observeEvent(input$pipe_ack, {
      ids <- selected_flags()
      if (length(ids)) pipe_step(bquote(acknowledge(p, id = .(ids), note = .(input$pipe_note))))
    })
    shiny::observeEvent(input$pipe_override, {
      ids <- selected_flags()
      if (length(ids)) pipe_step(bquote(override(p, id = .(ids), note = .(input$pipe_note))))
    })
    shiny::observeEvent(input$pipe_drop, {
      ids <- selected_flags()
      if (!length(ids)) return()
      p <- pipe()
      items <- intersect(p$flags$target[p$flags$id %in% ids], names(p$data$responses))
      if (!length(items)) {
        rv$pipe_msg <- list(error = "None of the selected flags is about a single item.")
        return()
      }
      pipe_step(bquote(drop_items(p, .(items), note = .(input$pipe_note))))
    })
    shiny::observeEvent(input$pipe_recal, {
      shiny::req(pipe())
      shiny::withProgress(message = "Calibrating...", value = 0.4,
                          pipe_step(bquote(calibrate(p, model = .(input$pipe_model)))))
    })
    output$pipe_msg <- shiny::renderUI({
      m <- rv$pipe_msg
      if (is.null(m)) return(NULL)
      shiny::tagList(
        if (!is.null(m$error)) shiny::div(class = "alert alert-danger", m$error),
        if (length(m$warnings)) shiny::div(class = "alert alert-warning",
                                           shiny::tags$pre(paste(m$warnings, collapse = "\n"))),
        if (!is.null(m$info)) shiny::div(class = "alert alert-info", m$info))
    })
    output$pipe_stages <- shiny::renderUI(wb_stage_table(pipe()))
    output$pipe_flags <- DT::renderDT({
      DT::datatable(pipe_tab(), rownames = FALSE, selection = "multiple",
                    options = list(pageLength = 10, scrollX = TRUE, dom = "tip"))
    })
    pipe_code <- shiny::reactive({
      code <- pipe()$code
      c(code[1], rv$pipe_data_code, code[-1])
    })
    output$pipe_code <- shiny::renderText(paste(pipe_code(), collapse = "\n"))
    output$dl_pipe <- shiny::downloadHandler(
      filename = function() "mirtverse-pipeline.rds",
      content = function(file) saveRDS(pipe(), file))
    output$dl_pipe_report <- shiny::downloadHandler(
      filename = function() "mirtverse-pipeline-report.html",
      content = function(file) {
        shiny::withProgress(message = "Building report...", value = 0.5,
                            suppressWarnings(pipeline_report(pipe(), file = file, open = FALSE)))
      })

    # ---- knowledge graph tab ----
    kg_src <- shiny::reactive({
      if (identical(input$kg_source, "upload")) {
        shiny::req(input$kg_q)
        res <- tryCatch({
          q <- read_any(input$kg_q$datapath, input$kg_q$name)
          renamed <- !"item" %in% names(q) && !is.numeric(q[[1]])
          if (renamed) names(q)[1] <- "item"
          pre <- if (!is.null(input$kg_pre)) read_any(input$kg_pre$datapath, input$kg_pre$name)
          kg <- as_mv_kg(q, edges = pre)
          code <- c(code_read(input$kg_q$name, "q"),
                    if (renamed) "names(q)[1] <- \"item\"",
                    if (!is.null(pre)) code_read(input$kg_pre$name, "pre"),
                    sprintf("kg <- as_mv_kg(q%s)", if (!is.null(pre)) ", edges = pre" else ""))
          list(kg = kg, code = code)
        }, error = function(e) list(error = conditionMessage(e)))
        return(res)
      }
      if (identical(input$kg_source, "fr"))
        return(list(kg = mirtverse::fractions_kg, code = "kg <- fractions_kg"))
      list(kg = mirtverse::fraction_subtraction_kg, code = "kg <- fraction_subtraction_kg")
    })
    kg_cur <- shiny::reactive({
      s <- kg_src()
      shiny::validate(shiny::need(is.null(s$error), s$error))
      s$kg
    })
    shiny::observeEvent(kg_cur(), {
      cn <- kg_concept_names(kg_cur())
      shiny::updateSelectizeInput(session, "kg_concepts", choices = cn,
                                  selected = cn[seq_len(min(2, length(cn)))])
      rv$kg_fit <- NULL
    })
    output$kg_plot <- shiny::renderPlot(gg_kg(kg_cur(), items = isTRUE(input$kg_show_items)),
                                        res = 96)
    output$kg_summary <- shiny::renderUI({
      kg <- kg_cur(); g <- glance(kg)
      pat <- if (g$acyclic && g$concepts <= 20) nrow(mv_kg_hierarchy(kg))
      shiny::p(sprintf("%d concepts, %d items, %d prerequisite edges.%s", g$concepts, g$items,
                       g$prerequisite,
                       if (!is.null(pat)) sprintf(" The prerequisites allow %d of %d mastery patterns.",
                                                  pat, 2^g$concepts) else ""))
    })
    output$kg_check <- DT::renderDT({
      chk <- mv_kg_check(kg_cur())
      if (!nrow(chk)) chk <- data.frame(check = "none", level = "", nodes = "",
                                        message = "No problems found.")
      wb_table(chk)
    })
    shiny::observeEvent(input$kg_fit, {
      kg <- kg_cur()
      shiny::req(length(input$kg_concepts) >= 1)
      d <- tryCatch(resp()$data, error = function(e) NULL)
      rv$kg_fit <- tryCatch({
        if (is.null(d)) stop("Load data on the Data tab first.")
        sub <- mv_kg_subset(kg, input$kg_concepts, items = d)
        if (length(kg_item_names(sub)) < 3)
          stop("Fewer than three items of the data measure the chosen concepts.")
        mod <- shiny::withProgress(message = "Fitting the model", value = 0.5,
                                   mv_kg_irt(sub, d, structure = input$kg_structure))
        list(model = mod, concepts = input$kg_concepts)
      }, error = function(e) list(error = conditionMessage(e)))
    })
    output$kg_fit_msg <- shiny::renderUI({
      f <- rv$kg_fit
      if (is.null(f)) return(shiny::helpText("Choose concepts and press Fit the model."))
      if (!is.null(f$error)) return(shiny::div(class = "alert alert-danger", f$error))
      NULL
    })
    output$kg_fit_tab <- DT::renderDT({
      f <- rv$kg_fit
      shiny::req(f, is.null(f$error))
      wb_table(glance(f$model))
    })
    output$kg_fcor <- shiny::renderText({
      f <- rv$kg_fit
      shiny::req(f, is.null(f$error), length(f$concepts) > 1)
      fc <- round(mirt::summary(f$model, verbose = FALSE)$fcor, 2)
      paste(c("Factor correlations:", utils::capture.output(print(fc))), collapse = "\n")
    })
    output$kg_code <- shiny::renderText({
      s <- kg_src()
      shiny::req(is.null(s$error))
      code <- c("library(mirtverse)", s$code, "kg", "mv_kg_check(kg)", "gg_kg(kg)")
      f <- rv$kg_fit
      if (!is.null(f) && is.null(f$error))
        code <- c(code, "# the model for the chosen concepts",
                  sprintf("sub <- mv_kg_subset(kg, c(%s), items = data)",
                          paste(sprintf("\"%s\"", f$concepts), collapse = ", ")),
                  sprintf("mod <- mv_kg_irt(sub, data, structure = \"%s\")", input$kg_structure),
                  "glance(mod)")
      paste(code, collapse = "\n")
    })

    script <- shiny::reactive({
      c("# Analysis generated by the mirtverse workbench",
        sprintf("# %s", format(Sys.time(), "%Y-%m-%d %H:%M")),
        "library(mirtverse)", "",
        "# 1. Data", resp()$code, "itemstats(data)", "",
        "# 2. Model", if (is.null(rv$fit_code)) "# (no model fitted yet)" else rv$fit_code,
        "glance(mod)", "",
        "# 3. Results", "interpret(mod)", "item_table(mod)", "tidy(mod)",
        "gg_wright(mod)", "gg_info(mod)", "item_card(mod, 1)", "",
        "# 4. Scores", sprintf("scores <- augment(mod, method = \"%s\")", input$score_method),
        sprintf("th <- mirt::fscores(mod, method = \"%s\", full.scores.SE = TRUE)", input$score_method),
        "mirt::empirical_rxx(th)     # empirical reliability of these scores",
        "write.csv(scores, \"mirtverse-scores.csv\", row.names = FALSE)",
        if (!is.null(rv$rt_code)) c("", "# 5. Response times", rv$rt_code), "",
        "# Report", sprintf("mv_report(%s, file = \"mirtverse-report.html\")",
                            if (!is.null(rv$sel)) "sel" else "mod"))
    })
    output$code <- shiny::renderText(paste(script(), collapse = "\n"))
    output$dl_code <- shiny::downloadHandler(
      filename = function() "mirtverse-analysis.R",
      content = function(file) writeLines(script(), file))
    output$dl_report <- shiny::downloadHandler(
      filename = function() "mirtverse-report.html",
      content = function(file) {
        shiny::withProgress(message = "Building report...", value = 0.5, {
          mv_report(if (!is.null(rv$sel)) rv$sel else model(), file = file,
                    title = input$rep_title,
                    author = if (nzchar(input$rep_author)) input$rep_author,
                    cards = isTRUE(input$rep_cards) && unidim(),
                    code = script(), open = FALSE)
        })
      })
  }
}

parse_num_list <- function(txt) {
  if (is.null(txt) || !nzchar(trimws(txt))) return(numeric())
  v <- suppressWarnings(as.numeric(strsplit(gsub("\\s", "", txt), "[,;]")[[1]]))
  v[!is.na(v)]
}

# Evaluate a pipeline step, keeping its warnings and error message.
wb_pipe_eval <- function(expr, vars) {
  env <- list2env(vars, parent = asNamespace("mirtverse"))
  warns <- character(0)
  value <- withCallingHandlers(
    tryCatch(eval(expr, env), error = function(e) e),
    warning = function(w) {
      warns <<- c(warns, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
  err <- if (inherits(value, "error")) conditionMessage(value)
  list(value = if (is.null(err)) value, error = err, warnings = warns)
}

# Empirical reliability of a scoring method (and the model's marginal
# reliability), for the Scores tab. People with an infinite standard error
# (ML scores for all-right or all-wrong patterns) are left out.
wb_score_rel <- function(mod, method = "EAP") {
  th <- tryCatch(mirt::fscores(mod, method = method, full.scores.SE = TRUE, verbose = FALSE),
                 error = function(e) NULL)
  emp <- NA_real_; dropped <- 0L
  if (!is.null(th)) {
    ok <- stats::complete.cases(th) & apply(is.finite(th), 1, all)
    dropped <- sum(!ok)
    if (sum(ok) > 2) emp <- tryCatch(unname(mirt::empirical_rxx(th[ok, , drop = FALSE])),
                                     error = function(e) NA_real_)
  }
  marg <- tryCatch(unname(mirt::marginal_rxx(mod)), error = function(e) NA_real_)
  list(empirical = emp, marginal = marg, dropped = dropped)
}

# The stage tracker: one row per stage with its status and open flags.
wb_stage_table <- function(p) {
  h <- htmltools::tags
  rows <- lapply(seq_len(nrow(p$stages)), function(i) {
    s <- p$stages[i, ]
    f <- p$flags[p$flags$stage == s$stage & p$flags$status == "open", , drop = FALSE]
    badge <- switch(s$status, done = "bg-success", "needs rerun" = "bg-warning text-dark",
                    "bg-light text-muted")
    h$tr(h$td(pipeline_stages$number[i]), h$td(pipeline_stages$label[i]),
         h$td(h$span(class = paste("badge", badge), s$status)),
         h$td(if (nzchar(s$summary) && s$summary != s$status) s$summary),
         h$td(if (nrow(f)) flag_counts(f)))
  })
  h$table(class = "table table-sm align-middle",
          h$thead(h$tr(h$th("#"), h$th("Stage"), h$th("Status"), h$th("Summary"),
                       h$th("Open flags"))),
          h$tbody(rows))
}
