test_that("workbench app builds and its server runs the main path", {
  skip_if_not_installed("shiny")
  app <- workbench_app()
  expect_s3_class(app, "shiny.appobj")
  shiny::testServer(workbench_server(), {
    session$setInputs(source = "example", example = names(example_datasets())[1],
                      items = paste0("Item.", 1:5), key = "", missing = "",
                      mode = "manual", itemtype = "2PL", nfact = 1, score_method = "EAP")
    expect_equal(ncol(resp()$data), 5)
    session$setInputs(fit = 1)
    expect_s4_class(rv$model, "SingleGroupClass")
    expect_match(paste(script(), collapse = "\n"), "mirt\\(data, 1, itemtype = \"2PL\"\\)")
    expect_equal(nrow(scores()), 1000)
    th <- mirt::fscores(rv$model, method = "EAP", full.scores.SE = TRUE)
    expect_equal(wb_score_rel(rv$model, "EAP")$empirical, unname(mirt::empirical_rxx(th)))
    expect_match(paste(script(), collapse = "\n"), "empirical_rxx")
  })
})

test_that("empirical reliability leaves out infinite standard errors", {
  mod <- mirt::mirt(expand.table(LSAT7), 1, "Rasch", verbose = FALSE)
  r <- wb_score_rel(mod, "ML")
  expect_gt(r$dropped, 0)
  expect_true(r$empirical > 0 && r$empirical < 1)
  expect_equal(r$marginal, unname(mirt::marginal_rxx(mod)))
})

test_that("the pipeline tab simulates an adaptive test", {
  skip_on_cran()
  skip_if_not_installed("mirtCAT")
  shiny::testServer(workbench_server(), {
    session$setInputs(source = "example", example = names(example_datasets())[1],
                      items = paste0("Item.", 1:5), key = "", missing = "",
                      pipe_title = "LSAT7", pipe_model = "2PL", pipe_strict = FALSE,
                      pipe_all = FALSE, pipe_note = "")
    session$setInputs(cat_n = 100, cat_max = 10, cat_sem = 0.5, cat_seed = 1, cat_run = 1)
    expect_match(rv$pipe_msg$error, "calibration first")
    session$setInputs(pipe_run = 1)
    session$setInputs(cat_run = 2)
    expect_null(rv$pipe_msg$error)
    expect_equal(cat_res()$summary$n, 100)
    expect_lte(cat_res()$summary$mean_items, 5)
    expect_match(paste(pipe_code(), collapse = "\n"), "simulate_cat\\(p, n = 100L")
  })
})

test_that("the pipeline tab runs the gates and records decisions", {
  skip_if_not_installed("shiny")
  shiny::testServer(workbench_server(), {
    session$setInputs(source = "example", example = names(example_datasets())[3],
                      items = names(mirt::SAT12), key = "", missing = "",
                      pipe_title = "SAT12", pipe_model = "2PL", pipe_strict = FALSE,
                      pipe_all = FALSE, pipe_note = "")
    session$setInputs(pipe_run = 1)
    expect_s3_class(rv$pipe, "mv_pipeline")
    expect_equal(rv$pipe$stages$status[rv$pipe$stages$stage == "calibration"], "done")
    expect_null(rv$pipe_msg$error)
    tab <- pipe_tab()
    expect_true(nrow(tab) > 0)
    code <- paste(pipe_code(), collapse = "\n")
    expect_match(code, "key2binary")
    expect_match(code, "calibrate\\(p, model = \"2PL\"\\)")

    # a decision on the first open flag
    first <- tab$id[1]
    session$setInputs(pipe_flags_rows_selected = 1, pipe_note = "Checked")
    if (tab$level[1] == "block") session$setInputs(pipe_override = 1) else
      session$setInputs(pipe_ack = 1)
    expect_true(rv$pipe$flags$status[rv$pipe$flags$id == first] %in% c("acknowledged", "overridden"))
    expect_match(paste(pipe_code(), collapse = "\n"), "note = \"Checked\"")

    # nothing selected gives a message, not an error
    session$setInputs(pipe_flags_rows_selected = NULL, pipe_ack = 2)
    expect_match(rv$pipe_msg$error, "Select one or more flags")

    # drop an item, then recalibrate
    open_tab <- pipe_tab()
    item <- open_tab$target[open_tab$target %in% names(rv$pipe$data$responses)][1]
    if (!is.na(item)) {
      row <- match(item, open_tab$target)
      session$setInputs(pipe_flags_rows_selected = row, pipe_drop = 1)
      expect_false(item %in% names(rv$pipe$data$responses))
      session$setInputs(pipe_recal = 1)
      expect_equal(rv$pipe$stages$status[rv$pipe$stages$stage == "calibration"], "done")
    }
    expect_s3_class(wb_stage_table(rv$pipe), "shiny.tag")
  })
})

test_that("pipeline steps keep warnings and errors", {
  r <- mirtverse:::wb_pipe_eval(quote(warning("careful")), list())
  expect_equal(r$warnings, "careful")
  r <- mirtverse:::wb_pipe_eval(quote(stop("no")), list())
  expect_equal(r$error, "no")
  expect_null(r$value)
})

test_that("helpers parse inputs", {
  expect_equal(mirtverse:::parse_num_list("1, 2;3"), c(1, 2, 3))
  expect_equal(mirtverse:::parse_num_list(""), numeric())
  expect_match(mirtverse:::read_code("x.xlsx"), "read_excel")
})

test_that("the knowledge graph tab draws, checks and fits a graph", {
  skip_if_not_installed("shiny")
  shiny::testServer(workbench_server(), {
    session$setInputs(source = "example", example = "Fraction subtraction (20 items, N = 536)",
                      items = names(fraction_subtraction), key = "", missing = "",
                      kg_source = "fs", kg_show_items = TRUE, kg_structure = "correlated")
    expect_s3_class(kg_cur(), "mv_kg")
    expect_match(output$kg_code, "fraction_subtraction_kg")
    session$setInputs(kg_concepts = c("separate_whole", "common_denominator"), kg_fit = 1)
    expect_s4_class(rv$kg_fit$model, "SingleGroupClass")
    expect_equal(mirt::extract.mirt(rv$kg_fit$model, "nfact"), 2)
    expect_match(output$kg_code, "mv_kg_subset\\(kg, c\\(\"separate_whole\", \"common_denominator\"\\)")
    session$setInputs(kg_source = "fr")
    expect_equal(glance(kg_cur())$concepts, 6)
  })
})

test_that("the standard setting tab runs rounds on the pipeline", {
  skip_if_not_installed("shiny")
  shiny::testServer(workbench_server(), {
    session$setInputs(source = "example", example = names(example_datasets())[1],
                      items = paste0("Item.", 1:5), key = "", missing = "",
                      pipe_title = "LSAT", pipe_model = "2PL", pipe_strict = FALSE,
                      pipe_all = FALSE, pipe_note = "")
    session$setInputs(pipe_run = 1)
    expect_s3_class(rv$pipe, "mv_pipeline")
    sheet <- rating_sheet(rv$pipe, panelists = 3, labels = c("Fail", "Pass"))
    sheet$rating <- rep(c(0.5, 0.6, 0.7), each = 5)
    sheet$pass_rate[c(1, 6, 11)] <- c(60, 70, 80)
    f <- tempfile(fileext = ".csv")
    utils::write.csv(sheet, f, row.names = FALSE)
    session$setInputs(std_method = "modified_angoff", std_labels = "Fail, Pass", std_adjust = 0,
                      std_rp = 0.67, std_rp_rule = "fixed", std_guess = NA,
                      std_bm_cut = "before", std_file = list(datapath = f, name = "round1.csv"))
    session$setInputs(std_run = 1)
    expect_null(rv$std_msg$error)
    expect_equal(rv$pipe$standards$panel$raw, 3 * 0.6 + 2 * 0.6, tolerance = 1e-8)
    expect_true(any(grepl("read.csv(\"round1.csv\")", rv$pipe$code, fixed = TRUE)))
    expect_equal(rv$pipe$standards$beuk$mean_pass_rate, 0.7)
    session$setInputs(std_run = 2)
    expect_equal(rv$pipe$standards$panel$round, 1:2)
    session$setInputs(std_reset = 1)
    expect_null(rv$pipe$standards)
  })
})
