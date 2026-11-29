# Crews run with scripted chats: Each agent is a function that returns an
# object with chat_structured(), so no model, key or network is needed.

fake_agent_chat <- function(role, state = new.env()) {
  state$n <- 0L
  function(system_prompt) {
    list(chat_structured = function(prompt, ..., type = NULL, echo = "none") {
      state$n <- state$n + 1L
      if (grepl("assessment designer", system_prompt)) {
        return(list(construct = "Adding and subtracting fractions", use = "plan instruction",
                    population = "Grade 6 students", item_types = list("mc"),
                    reliability = 0.8,
                    cells = data.frame(content = c("Like denominators", "Unlike denominators"),
                                       cognitive = c("", ""), n = c(2L, 2L))))
      }
      if (grepl("now revising", system_prompt)) {
        old <- sub("\n.*", "", sub(".*Item:\n", "", prompt))
        return(list(stem = paste("Revised:", old), options = c("1/2", "2/8", "1/8", "2/4 + 1"),
                    key = "A", rationales = c("Correct", "Adds tops and bottoms",
                                               "Multiplies", "Nonsense")))
      }
      if (grepl("assessment developer", system_prompt)) {
        k <- regmatches(prompt, regexpr("Write [0-9]+", prompt))
        m <- as.integer(sub("Write ", "", k))
        cell <- sub("\n.*", "", sub(".*Content: ", "", prompt))
        items <- lapply(seq_len(m), function(i) list(
          stem = sprintf("%s question %d: %s?", cell, i, paste(sample(letters, 6), collapse = "")),
          options = c("one", "two", "three", "four"), key = "A",
          rationales = c("Correct", "Wrong", "Wrong", "Wrong")))
        return(list(items = items))
      }
      if (grepl("subject-matter expert", system_prompt)) {
        # the first item written disagrees with its key until it is revised
        ans <- if (grepl("question 1:", prompt) && grepl("Like denominators", prompt) && !grepl("Revised", prompt)) "B" else "A"
        return(list(answer = ans, defensible = list(ans),
                    distractors = data.frame(option = c("B", "C", "D"), plausible = TRUE,
                                             partly_correct = FALSE), note = ""))
      }
      if (grepl("fairness and accessibility", system_prompt)) return(list(concern = ""))
      stop("unexpected request: ", substr(system_prompt, 1, 60))
    })
  }
}

fake_crew <- function(...) {
  mv_crew(mv_agent("designer", chat = fake_agent_chat("designer")),
          mv_agent("writer", chat = fake_agent_chat("writer")),
          mv_agent("reviewer", chat = fake_agent_chat("reviewer")),
          dir = withr::local_tempdir(.local_envir = parent.frame(2)), ...)
}

test_that("mv_agent and mv_crew build a crew with defaults for missing roles", {
  a <- mv_agent("writer", provider = "ollama", model = "qwen3.5")
  expect_s3_class(a, "mv_agent")
  expect_error(mv_agent("writer", chat = "nope"), "chat object")
  crew <- mv_crew(a, budget_usd = 2)
  expect_s3_class(crew, "mv_crew")
  expect_equal(crew$reviewer$provider, "ollama")   # reviewer falls back to the writer's model
  expect_error(mv_crew(a, a), "one agent per role")
  expect_output(print(crew), "writer")
})

test_that("a crew drafts a blueprint and stops for a person", {
  crew <- fake_crew()
  p <- run_crew(mv_pipeline("Fractions"), crew, brief = "Grade 6 fractions quiz", verbose = FALSE)
  cp <- checkpoint(p)
  expect_s3_class(cp, "mv_checkpoint")
  expect_equal(cp$stage, "blueprint")
  expect_equal(nrow(p$blueprint$cells), 2)
  expect_true(any(grepl("set_blueprint(p, cells = data.frame(", p$code, fixed = TRUE)))
  expect_output(print(cp), "Crew checkpoint: Blueprint")
  expect_error(run_crew(p, verbose = FALSE), "waiting for a decision")
  lg <- crew_log(p)
  expect_true(all(c("proposed", "requests", "checkpoint") %in% lg$action))
})

test_that("approving moves the crew through generation, revision and review", {
  crew <- fake_crew()
  p <- run_crew(mv_pipeline("Fractions"), crew, brief = "Grade 6 fractions quiz", verbose = FALSE)
  p <- decide(p, "approve", note = "Fine", verbose = FALSE)
  # generation: the key check found a disagreement, the writer revised it
  expect_true(any(grepl("revise_items(p", p$code, fixed = TRUE)))
  expect_true(any(grepl("revised by", p$items$source)))
  expect_false("key_check" %in% flags(p, stage = "generation")$check)
  # coverage is met, so with no open review flags the crew goes on to review
  cp <- checkpoint(p)
  expect_equal(cp$stage, "review")
  expect_equal(cp$kind, "reviews")
  expect_true(file.exists(cp$packet))
  expect_error(decide(p, "approve", verbose = FALSE), "human reviews")

  pk <- utils::read.csv(cp$packet, stringsAsFactors = FALSE)
  rv <- rbind(transform(pk, reviewer = "R1"), transform(pk, reviewer = "R2"))
  rv$decision <- "accept"; rv$aligned <- "yes"; rv$sensitivity <- "no"
  p <- decide(p, "approve", reviews = rv, verbose = FALSE)
  expect_equal(p$crew_state$status, "done")
  expect_true(all(p$items$status[p$items$status != "rejected"] == "approved"))
  lg <- crew_log(p)
  expect_true(all(c("wrote", "checked", "revised", "screened", "approve", "finished") %in% lg$action))
  expect_true(all(lg$requests[lg$action == "requests"] > 0))
})

test_that("edit rejects items and the crew writes replacements", {
  crew <- fake_crew(ask = "always")
  p <- run_crew(mv_pipeline("Fractions"), crew, brief = "Grade 6 fractions quiz", verbose = FALSE)
  p <- decide(p, "approve", verbose = FALSE)
  expect_equal(checkpoint(p)$stage, "generation")
  n <- nrow(p$items)
  drop <- p$items$id[1]
  p <- decide(p, "edit", drop = drop, note = "Too easy", verbose = FALSE)
  expect_equal(p$items$status[1], "rejected")
  expect_gt(nrow(p$items), n)                   # a replacement for the short cell
  expect_equal(checkpoint(p)$stage, "generation")
  expect_true(any(grepl("reject_items(p", p$code, fixed = TRUE)))
  p <- decide(p, "stop", verbose = FALSE)
  expect_equal(p$crew_state$status, "stopped")
})

test_that("approving block flags needs a note", {
  crew <- fake_crew(max_rounds = 0)
  p <- run_crew(mv_pipeline("Fractions"), crew, brief = "Grade 6 fractions quiz", verbose = FALSE)
  p <- decide(p, "approve", verbose = FALSE)
  cp <- checkpoint(p)
  expect_equal(cp$stage, "generation")
  expect_true("block" %in% cp$flags$level)
  expect_error(decide(p, "approve", verbose = FALSE), "needs a `note`")
  p <- decide(p, "approve", note = "Key confirmed by the content lead", verbose = FALSE)
  expect_true("overridden" %in% flags(p, status = "all")$status)
})

test_that("the crew budget stops requests", {
  ch <- function(sp) list(chat_structured = function(...) list(concern = ""),
                          get_cost = function() 3)
  crew <- mv_crew(mv_agent("designer", chat = ch), budget_usd = 1)
  crew$ledger$cost <- 1.5
  expect_error(agent_chat(crew$designer, "x")$chat_structured("hi"), "budget")
})

test_that("mv_tools() turns the analysis tools into ellmer tools", {
  skip_if_not_installed("ellmer")
  dir <- withr::local_tempdir()
  tools <- mv_tools(dir)
  nms <- vapply(tools, function(t) t@name, "")
  expect_true(all(c("fit_model", "check_items", "check_dif", "score_people") %in% nms))
  expect_false("run_r" %in% nms)
  expect_true("run_r" %in% vapply(mv_tools(dir, allow_run = TRUE), function(t) t@name, ""))
  fit <- mv_tools(dir, tools = "fit_model")[[1]]
  out <- fit(data = "Science", model = "graded")
  expect_match(out, "392 people")
  expect_error(mv_tools(dir, tools = "nope"), "Unknown tool")
})

test_that("the workbench Agents tab shows a checkpoint and records decisions", {
  skip_if_not_installed("shiny")
  crew <- fake_crew()
  p <- run_crew(mv_pipeline("Fractions"), crew, brief = "Grade 6 fractions quiz", verbose = FALSE)
  shiny::testServer(workbench_server(NULL, p), {
    session$setInputs(source = "example", example = names(example_datasets())[1])
    expect_equal(checkpoint(rv$pipe)$stage, "blueprint")
    expect_match(paste(as.character(output$crew_checkpoint$html)), "Blueprint")
    session$setInputs(crew_note = "Looks right", crew_approve = 1)
    expect_null(rv$crew_msg$error)
    expect_equal(checkpoint(rv$pipe)$stage, "review")
    expect_equal(checkpoint(rv$pipe)$kind, "reviews")
    pr <- checkpoint(rv$pipe)$proposal
    session$setInputs(crew_proposal_rows_selected = 1, crew_edit = 1)
    expect_equal(rv$pipe$items$status[rv$pipe$items$id == pr$id[1]], "rejected")
    session$setInputs(crew_stop = 1)
    expect_equal(rv$pipe$crew_state$status, "stopped")
    expect_true(nrow(crew_log(rv$pipe)) > 5)
  })
})

test_that("revision rounds count per item, and weak distractors get one round", {
  crew <- fake_crew(ask = "always")
  p <- run_crew(mv_pipeline("Fractions"), crew, brief = "Grade 6 fractions quiz", verbose = FALSE)
  p <- decide(p, "approve", verbose = FALSE)
  rev <- p$crew_state$revisions
  expect_true(length(rev) >= 1 && all(rev >= 1))
  first <- names(rev)[1]
  p <- decide(p, "edit", drop = p$items$id[nrow(p$items)], note = "Drop one", verbose = FALSE)
  expect_equal(p$crew_state$revisions[[first]], rev[[first]])   # not revised again

  # an open distractor flag on an item revised once is left for the person;
  # a disputed key on the same item still gets its second round
  f <- p$flags[1, ]
  f$stage <- "generation"; f$status <- "open"; f$level <- "review"
  f$check <- "distractor"; f$target <- first
  p$flags <- rbind(p$flags, f)
  p$crew_state$revisions[[first]] <- 1L
  expect_false(first %in% crew_revisable(p))
  f$check <- "key_check"; f$level <- "block"
  p$flags <- rbind(p$flags, f)
  expect_true(first %in% crew_revisable(p))
  p$crew_state$revisions[[first]] <- 2L
  expect_false(first %in% crew_revisable(p))
})

test_that("the review packet says when the AI screen found no concerns", {
  crew <- fake_crew()
  p <- run_crew(mv_pipeline("Fractions"), crew, brief = "Grade 6 fractions quiz", verbose = FALSE)
  p <- decide(p, "approve", verbose = FALSE)
  pk <- utils::read.csv(checkpoint(p)$packet, stringsAsFactors = FALSE)
  expect_true(all(pk$ai_screen == "No concerns"))
})
