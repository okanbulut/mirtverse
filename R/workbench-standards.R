# The workbench's Standard setting tab: Run Angoff, modified Angoff, Yes/No
# or Bookmark rounds (set_standards()) on the pipeline from the Pipeline tab.

wb_std_methods <- c("Angoff" = "angoff", "Modified Angoff (rounds with feedback)" = "modified_angoff",
                    "Yes/No Angoff" = "yes_no", "Bookmark" = "bookmark")

wb_std_ui <- function(card) {
  bslib::nav_panel("11. Standard setting", bslib::layout_sidebar(
    sidebar = bslib::sidebar(width = 340,
      shiny::helpText("Turn a standard-setting panel's ratings into cut scores, one round at a time. It works on the calibrated pipeline from the Pipeline tab; each round becomes the pipeline's cuts."),
      shiny::selectInput("std_method", "Method", wb_std_methods, "modified_angoff"),
      shiny::textInput("std_labels", "Performance levels, lowest first (comma separated)", "Fail, Pass"),
      shiny::conditionalPanel("input.std_method == 'bookmark'",
        shiny::numericInput("std_rp", "Response probability (RP)", 0.67, min = 0.05, max = 0.95, step = 0.01),
        shiny::selectInput("std_rp_rule", "RP rule", c(
          "Same RP for every item" = "fixed",
          "Adjusted for guessing: g + (1 - g) x RP" = "guessing")),
        shiny::conditionalPanel("input.std_rp_rule == 'guessing'",
          shiny::numericInput("std_guess", "Chance level when the model has no guessing parameter (e.g. 0.25)",
                              NA, min = 0, max = 0.95, step = 0.05)),
        shiny::selectInput("std_bm_cut", "The cut is at", c(
          "The page before the bookmark" = "before", "The bookmarked page" = "at",
          "Midway between them" = "midpoint"))),
      shiny::tags$hr(),
      shiny::numericInput("std_panelists", "Number of panelists", 6, min = 1, step = 1),
      shiny::downloadButton("dl_std_sheet", "Download a blank rating sheet"),
      shiny::tags$hr(),
      shiny::fileInput("std_file", "Upload the panel's ratings for this round",
                       accept = c(".csv", ".tsv", ".txt", ".xlsx")),
      shiny::conditionalPanel("input.std_method != 'bookmark'",
        shiny::selectInput("std_compromise", "Adopted cut", c(
          "The panel's cut" = "none",
          "The Beuk compromise (needs a pass_rate column)" = "beuk")),
        shiny::helpText("Fill the pass_rate column (each panelist's expected pass rate, on any one of their rows) to get the Beuk reality check.")),
      shiny::numericInput("std_adjust", "Move the adopted cut by this many SEJs (e.g. -1)", 0, step = 0.5),
      shiny::actionButton("std_run", "Run this round", class = "btn-primary w-100"),
      shiny::actionButton("std_reset", "Start a new study", class = "w-100 mt-2")),
    shiny::uiOutput("std_msg"),
    shiny::conditionalPanel("input.std_method == 'bookmark'",
      card("Ordered item booklet", shiny::helpText("Panelists page through the items in this order and bookmark the first page a borderline candidate would not master."),
           DT::DTOutput("std_booklet"))),
    card("Panel cuts by round", DT::DTOutput("std_panel"), shiny::plotOutput("std_plot", height = "320px")),
    shiny::conditionalPanel("input.std_method != 'bookmark'",
      card("Items to discuss before the next round",
           shiny::helpText("Largest disagreement first. model_at_cut is the probability (or expected score) the model gives a candidate at the panel's cut; observed is the proportion correct (mean score) in the data."),
           DT::DTOutput("std_feedback"))),
    shiny::conditionalPanel("input.std_method != 'bookmark'",
      card("Beuk reality check", DT::DTOutput("std_beuk"),
           shiny::plotOutput("std_beuk_plot", height = "320px"))),
    card("Impact: Share of test takers in each level", DT::DTOutput("std_impact")),
    card("Panelists", DT::DTOutput("std_panelists_tab"))))
}

wb_std_server <- function(input, output, session, rv) {
  std_pipe <- shiny::reactive({
    shiny::validate(shiny::need(rv$pipe, "Run intake and calibration in the Pipeline tab, or load a saved pipeline there."))
    shiny::validate(shiny::need(rv$pipe$model, "Calibrate the pipeline in the Pipeline tab first."))
    rv$pipe
  })
  labels <- shiny::reactive({
    x <- trimws(strsplit(input$std_labels %||% "", ",")[[1]])
    x[nzchar(x)]
  })
  output$dl_std_sheet <- shiny::downloadHandler(
    filename = function() sprintf("rating-sheet-%s.csv",
                                  if (input$std_method == "bookmark") "bookmark" else "angoff"),
    content = function(file) {
      sheet <- rating_sheet(std_pipe(), panelists = max(1L, as.integer(input$std_panelists)),
                            method = if (input$std_method == "bookmark") "bookmark" else "angoff",
                            labels = labels())
      utils::write.csv(sheet, file, row.names = FALSE, na = "")
    })
  shiny::observeEvent(input$std_run, {
    p <- std_pipe()
    if (is.null(input$std_file)) {
      rv$std_msg <- list(error = "Upload the panel's ratings first.")
      return()
    }
    ratings <- tryCatch(read_any(input$std_file$datapath, input$std_file$name),
                        error = function(e) e)
    if (inherits(ratings, "error")) {
      rv$std_msg <- list(error = conditionMessage(ratings))
      return()
    }
    bm <- input$std_method == "bookmark"
    guess <- input$std_guess
    if (!length(guess) || is.na(guess)) guess <- NULL
    expr <- if (bm)
      bquote(set_standards(p, ratings, method = "bookmark", labels = .(labels()), rp = .(input$std_rp),
                           rp_rule = .(input$std_rp_rule), guess = .(guess),
                           bookmark_cut = .(input$std_bm_cut), adjust = .(input$std_adjust)))
    else bquote(set_standards(p, ratings, method = .(input$std_method), labels = .(labels()),
                              adjust = .(input$std_adjust),
                              compromise = .(input$std_compromise %||% "none")))
    res <- shiny::withProgress(message = "Running the round...", value = 0.5,
                               wb_pipe_eval(expr, list(p = p, ratings = ratings)))
    if (inherits(res$value, "mv_pipeline")) {
      q <- res$value
      n <- length(q$code)
      q$code <- c(q$code[-n], sprintf("ratings <- read.csv(\"%s\")", input$std_file$name), q$code[n])
      rv$pipe <- q
    }
    rv$std_msg <- list(error = res$error, warnings = res$warnings)
  })
  shiny::observeEvent(input$std_reset, {
    p <- std_pipe()
    p$standards <- NULL
    rv$pipe <- p
    rv$std_msg <- list(info = "The next round starts a new study at round 1.")
  })
  output$std_msg <- shiny::renderUI({
    m <- rv$std_msg
    if (is.null(m)) return(NULL)
    shiny::tagList(
      if (!is.null(m$error)) shiny::div(class = "alert alert-danger", m$error),
      if (length(m$warnings)) shiny::div(class = "alert alert-warning",
                                         shiny::tags$pre(paste(m$warnings, collapse = "\n"))),
      if (!is.null(m$info)) shiny::div(class = "alert alert-info", m$info))
  })
  output$std_booklet <- DT::renderDT({
    g <- input$std_guess
    wb_table(item_map(std_pipe(), rp = input$std_rp, rp_rule = input$std_rp_rule,
                      guess = if (length(g) && !is.na(g)) g))
  })
  std <- shiny::reactive({
    s <- std_pipe()$standards
    shiny::validate(shiny::need(s, "Upload the panel's ratings and run the first round."))
    s
  })
  output$std_panel <- DT::renderDT(wb_table(std()$panel))
  output$std_plot <- shiny::renderPlot({
    std()
    gg_standards(std_pipe())
  })
  output$std_feedback <- DT::renderDT({
    shiny::validate(shiny::need(std()$feedback, "Item feedback comes with the Angoff methods."))
    wb_table(std()$feedback)
  })
  output$std_beuk <- DT::renderDT({
    shiny::validate(shiny::need(std()$beuk, "Fill the pass_rate column of the rating sheet to see the Beuk compromise."))
    wb_table(std()$beuk)
  })
  output$std_beuk_plot <- shiny::renderPlot({
    shiny::req(std()$beuk)
    gg_standards(std_pipe(), type = "beuk")
  })
  output$std_impact <- DT::renderDT({
    imp <- as.data.frame(std()$impact)
    wb_table(imp[imp$round == max(imp$round), , drop = FALSE])
  })
  output$std_panelists_tab <- DT::renderDT({
    pan <- as.data.frame(std()$panelists)
    wb_table(pan[pan$round == max(pan$round), , drop = FALSE])
  })
}
