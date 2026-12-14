test_that("the CTT app builds and its steps compute", {
  skip_on_cran()
  expect_s3_class(ctt_app(), "shiny.appobj")
  expect_true(all(file.exists(file.path(ctt_teach_dir(), paste0(
    c("data", "explore", "correlations", "items", "reliability", "split", "validity", "dif", "report"),
    ".md")))))
  shiny::testServer(ctt_server(NULL), {
    session$setInputs(source = "example", example = "nfc")
    s <- setup()
    session$setInputs(items = s$items, criteria = s$criteria, groups = s$groups, key = "",
                      missing = "", reverse = character(), leave_out = character(),
                      cor_method = "auto", split_type = "odd-even", split_seed = 2022,
                      sb_target = 0.9, sb_items = 8, band_score = 80, crit = "self_control",
                      rel_crit_1 = 0.791, rel_crit_2 = 0.817, rel_crit_3 = 0.783)
    expect_equal(x()$n, 1209)
    # the two sets are the positively and negatively worded items
    rev <- names(nfc_key)[nfc_key == -1]
    expect_true(setequal(sides()$a, rev) || setequal(sides()$b, rev))
    session$setInputs(reverse = rev)
    expect_null(sides())
    expect_equal(round(sp()$r, 3), 0.807)
    # the pair tables match the correlation matrix
    m <- cr()$matrix; m[upper.tri(m, diag = TRUE)] <- NA
    expect_equal(cor_pairs()$r[1], min(m, na.rm = TRUE))
    expect_equal(cor_pairs()$r[nrow(cor_pairs())], max(m, na.rm = TRUE))
    expect_equal(nrow(cor_pairs()), choose(16, 2))
    expect_equal(relc(), c(0.791, 0.817, 0.783))
    # one reliability alone corrects only that criterion
    session$setInputs(rel_crit_1 = NA, rel_crit_3 = NA)
    expect_equal(relc(), c(NA, 0.817, NA))
    expect_equal(sum(!is.na(vd()$table$corrected)), 1)
    expect_false(is.na(vd()$table$corrected[2]))
    session$setInputs(rel_crit_1 = 0.791, rel_crit_3 = 0.783)
    session$setInputs(leave_out = "nfc01")
    expect_equal(ncol(x()$items), 15)
    session$setInputs(leave_out = character(), dif_group = "sex", dif_ref = "Female",
                      dif_focal = "Male", dif_method = "logistic", dif_purify = FALSE, run_dif = 1)
    expect_equal(nrow(dif_res()$table), 16)
    sc <- script()
    expect_true(any(grepl("ctt_dif(x, group = \"sex\"", sc, fixed = TRUE)))
    expect_true(any(grepl("rel_criteria = c(0.791, 0.817, 0.783)", sc, fixed = TRUE)))
    f <- tempfile(fileext = ".html")
    ctt_report(x(), f, rel_criteria = relc(), dif = dif_res(), code = sc, open = FALSE)
    expect_gt(file.size(f), 10000)
    session$setInputs(example = "sat12")
    s <- setup()
    session$setInputs(items = s$items, key = s$key, missing = s$missing, criteria = character(),
                      groups = character())
    expect_equal(x()$type, "binary")
    expect_false(is.null(it()$distractors))
  })
})

test_that("the CTT script runs in a fresh R session", {
  skip_on_cran()
  shiny::testServer(ctt_server(NULL), {
    session$setInputs(source = "example", example = "science")
    s <- setup()
    session$setInputs(items = s$items, criteria = character(), groups = character(), key = "",
                      missing = "", reverse = character(), leave_out = character())
    code <- script()
    code <- code[!grepl("^(ctt_report|launch_workbench)", code)]
    env <- new.env()
    expect_no_error(suppressMessages(eval(parse(text = code), envir = env)))
  })
})
