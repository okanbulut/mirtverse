# The workbench's Agents tab: Start an agent crew (run_crew()) on the
# pipeline from the Pipeline tab, see each checkpoint, and decide.

wb_crew_providers <- c("Claude" = "claude", "OpenAI" = "openai", "Ollama (local)" = "ollama",
                       "Recorded answers (replay)" = "replay")

wb_crew_ui <- function(card) {
  role_input <- function(role, label, default)
    shiny::div(class = "d-flex gap-2",
      shiny::div(style = "flex: 1.2", shiny::selectInput(paste0("crew_", role), label,
                                                         wb_crew_providers, default)),
      shiny::div(style = "flex: 1", shiny::textInput(paste0("crew_", role, "_model"), "Model",
                                                     placeholder = "default")))
  bslib::nav_panel("10. Agents", bslib::layout_sidebar(
    sidebar = bslib::sidebar(width = 360,
      shiny::helpText("A crew of language-model agents drafts the blueprint, writes and checks items, and prepares human review. It stops at checkpoints, where you approve, edit or stop. It works on the pipeline shown in the Pipeline tab."),
      shiny::textAreaInput("crew_brief", "Brief: What the test measures, for whom, and how scores are used",
                           rows = 4, placeholder = "A 20-item multiple-choice quiz on adding and subtracting fractions for grade 6, used to plan instruction."),
      role_input("designer", "Designer", "claude"),
      role_input("writer", "Writer", "claude"),
      role_input("reviewer", "Reviewer", "claude"),
      shiny::selectInput("crew_ask", "Stop for a person", c(
        "At review or block flags" = "review", "At block flags only" = "block",
        "After every stage" = "always")),
      shiny::numericInput("crew_budget", "Budget (US dollars, empty for none)", 5, min = 0),
      shiny::actionButton("crew_start", "Start the crew", class = "btn-primary w-100"),
      shiny::tags$hr(),
      shiny::downloadButton("dl_crew_pipe", "Download pipeline (.rds)")),
    shiny::uiOutput("crew_msg"),
    card("Checkpoint", shiny::uiOutput("crew_checkpoint"),
         shiny::uiOutput("crew_reviews_ui"),
         shiny::textInput("crew_note", "Note (needed to approve block flags)", width = "100%"),
         shiny::div(class = "d-flex gap-2 flex-wrap",
           shiny::actionButton("crew_approve", "Approve", class = "btn-success"),
           shiny::actionButton("crew_edit", "Reject selected items and rerun"),
           shiny::actionButton("crew_stop", "Stop the crew", class = "btn-outline-danger"))),
    card("Open flags at this checkpoint", DT::DTOutput("crew_flags")),
    card("What the agents proposed",
         shiny::helpText("Select items here to reject them with the button above."),
         DT::DTOutput("crew_proposal")),
    card("Crew log", DT::DTOutput("crew_log_tab"))))
}

wb_crew_server <- function(input, output, session, rv) {
  crew_step <- function(expr, ...) {
    res <- shiny::withProgress(message = "The crew is working...", value = 0.3,
                               wb_pipe_eval(expr, list(p = rv$pipe, ...)))
    if (inherits(res$value, "mv_pipeline")) rv$pipe <- res$value
    rv$crew_msg <- list(error = res$error, warnings = res$warnings)
    is.null(res$error)
  }
  make_agent <- function(role) {
    model <- trimws(input[[paste0("crew_", role, "_model")]] %||% "")
    mv_agent(role, provider = input[[paste0("crew_", role)]],
             model = if (nzchar(model)) model)
  }
  shiny::observeEvent(input$crew_start, {
    brief <- trimws(input$crew_brief %||% "")
    p <- rv$pipe
    if (is.null(p)) p <- mv_pipeline("Assessment pipeline", verbose = FALSE)
    if (is.null(p$blueprint) && !nzchar(brief)) {
      rv$crew_msg <- list(error = "Write a brief first: The designer drafts the blueprint from it.")
      return()
    }
    crew <- tryCatch(mv_crew(make_agent("designer"), make_agent("writer"), make_agent("reviewer"),
                             ask = input$crew_ask,
                             budget_usd = if (isTRUE(input$crew_budget > 0)) input$crew_budget,
                             dir = tempdir()),
                     error = function(e) e)
    if (inherits(crew, "error")) {
      rv$crew_msg <- list(error = conditionMessage(crew))
      return()
    }
    rv$pipe <- p
    crew_step(quote(run_crew(p, crew, brief = brief, verbose = FALSE)), crew = crew,
              brief = if (nzchar(brief)) brief)
  })
  cp <- shiny::reactive({
    shiny::validate(shiny::need(rv$pipe, "Start the crew with a brief, or load a pipeline in the Pipeline tab."))
    checkpoint(rv$pipe)
  })
  output$crew_checkpoint <- shiny::renderUI({
    x <- cp()
    st <- rv$pipe$crew_state
    if (is.null(x)) {
      msg <- if (is.null(st)) "The crew has not run on this pipeline yet." else
        switch(st$status, done = "The crew finished. Continue in the Pipeline tab or in R.",
               stopped = "The crew was stopped. Continue in the Pipeline tab or in R.",
               "The crew is not waiting for a decision.")
      return(shiny::p(msg))
    }
    shiny::tagList(
      shiny::h5(x$label),
      shiny::p(x$reason),
      shiny::p(shiny::strong("The crew recommends: "), x$recommend),
      if (identical(x$kind, "reviews"))
        shiny::p("Download the review packet, have at least two reviewers fill in the decision, aligned and sensitivity columns, then upload it and press Approve."))
  })
  output$crew_reviews_ui <- shiny::renderUI({
    x <- cp()
    if (is.null(x) || !identical(x$kind, "reviews")) return(NULL)
    shiny::tagList(
      shiny::downloadButton("dl_crew_packet", "Download the review packet"),
      shiny::fileInput("crew_reviews", "Completed review packet (.csv)", accept = ".csv"))
  })
  output$dl_crew_packet <- shiny::downloadHandler(
    filename = function() "review-packet.csv",
    content = function(file) file.copy(rv$pipe$crew_state$packet, file))
  flag_tab <- shiny::reactive({
    x <- cp()
    if (is.null(x)) return(data.frame())
    as.data.frame(x$flags[, c("id", "check", "target", "value", "level", "advice")])
  })
  output$crew_flags <- DT::renderDT(wb_table(flag_tab()))
  proposal <- shiny::reactive({
    x <- cp()
    if (is.null(x) || is.null(x$proposal)) return(data.frame())
    as.data.frame(x$proposal)
  })
  output$crew_proposal <- DT::renderDT(
    DT::datatable(proposal(), rownames = FALSE, selection = "multiple",
                  options = list(pageLength = 10, scrollX = TRUE, dom = "tip")))
  output$crew_log_tab <- DT::renderDT({
    shiny::req(rv$pipe)
    wb_table(as.data.frame(crew_log(rv$pipe)), digits = 4)
  })
  shiny::observeEvent(input$crew_approve, {
    x <- cp()
    if (is.null(x)) return()
    reviews <- if (identical(x$kind, "reviews")) input$crew_reviews$datapath
    if (identical(x$kind, "reviews") && is.null(reviews)) {
      rv$crew_msg <- list(error = "Upload the completed review packet first.")
      return()
    }
    crew_step(quote(decide(p, "approve", note = note, reviews = reviews, verbose = FALSE)),
              note = input$crew_note %||% "", reviews = reviews)
  })
  shiny::observeEvent(input$crew_edit, {
    x <- cp()
    if (is.null(x)) return()
    pr <- proposal()
    drop <- if ("id" %in% names(pr)) pr$id[input$crew_proposal_rows_selected]
    if (!length(drop)) {
      rv$crew_msg <- list(error = "Select the items to reject in the table of proposals.")
      return()
    }
    crew_step(quote(decide(p, "edit", drop = drop, note = note, verbose = FALSE)),
              drop = drop, note = input$crew_note %||% "")
  })
  shiny::observeEvent(input$crew_stop, {
    if (is.null(cp())) return()
    crew_step(quote(decide(p, "stop", note = note, verbose = FALSE)),
              note = input$crew_note %||% "")
  })
  output$crew_msg <- shiny::renderUI({
    m <- rv$crew_msg
    if (is.null(m)) return(NULL)
    shiny::tagList(
      if (!is.null(m$error)) shiny::div(class = "alert alert-danger", m$error),
      if (length(m$warnings)) shiny::div(class = "alert alert-warning",
                                         shiny::tags$pre(paste(unique(m$warnings), collapse = "\n"))))
  })
  output$dl_crew_pipe <- shiny::downloadHandler(
    filename = function() "mirtverse-crew-pipeline.rds",
    content = function(file) saveRDS(rv$pipe, file))
}
