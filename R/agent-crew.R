# Agent crews: Several language-model agents, each with its own role and
# model, run pipeline stages together and stop at checkpoints for a person.
# Agents propose, R computes (every check is a mirtverse function), people
# decide (acknowledge() and override() through decide()).

crew_roles <- c("designer", "writer", "reviewer")
crew_stages <- c("blueprint", "generation", "review")

#' Agents and crews that run pipeline stages with a person at each checkpoint
#'
#' An agent is a language model with a role. A crew is a team of agents that
#' runs the early stages of an assessment pipeline ([mv_pipeline()]) for you
#' and stops at checkpoints, where a person approves the work, changes it, or
#' stops the run. The agents propose; every check is the same mirtverse code
#' you would run by hand ([set_blueprint()], [generate_items()],
#' [verify_items()], [review_packet()]); and only a person can move the crew
#' past a checkpoint, with [decide()].
#'
#' The roles:
#'
#' * `designer`: Drafts the blueprint (construct, score use, content cells
#'   and their target counts) from a plain-language brief.
#' * `writer`: Writes items for the blueprint's cells and revises the items
#'   the checks flag ([revise_items()]).
#' * `reviewer`: Answers each multiple-choice item without the key to check
#'   it ([verify_items()]) and screens items for bias and accessibility
#'   problems before human review ([review_packet()] with `ai_screen = TRUE`).
#'
#' Each agent can use a different provider and model, so a local Ollama
#' model can write items while Claude or GPT reviews them. An agent can also
#' wrap any chat object from the ellmer package (`chat`), so providers that
#' [mv_ask_setup()] does not list work too.
#'
#' @param role the agent's role: `"designer"`, `"writer"` or `"reviewer"`.
#' @param provider,model the language model: `"claude"`, `"openai"`,
#'   `"ollama"` or `"replay"` (recorded answers, see [mv_llm_replay()]) and a
#'   model name. Defaults to the provider set with [mv_ask_setup()].
#' @param chat optional chat object from ellmer (for example
#'   `ellmer::chat_openai(model = "gpt-5.6")`), used instead of `provider`.
#'   The agent sends each request to a fresh copy of it with its own
#'   instructions. A function that takes a system prompt and returns an
#'   object with a `chat_structured()` method also works.
#' @param instructions optional extra instructions for this agent, added to
#'   every request it sends (for example a style guide for the writer).
#' @param name optional label for the agent in the crew log; defaults to the
#'   role.
#' @return `mv_agent()` returns an object of class `mv_agent`.
#' @seealso [run_crew()], [decide()], [crew_log()]
#' @examples
#' writer <- mv_agent("writer", provider = "ollama", model = "qwen3.5")
#' reviewer <- mv_agent("reviewer", provider = "claude")
#' crew <- mv_crew(mv_agent("designer", provider = "claude"), writer, reviewer,
#'                 budget_usd = 5)
#' crew
#' @export
mv_agent <- function(role = crew_roles, provider = NULL, model = NULL, chat = NULL,
                     instructions = NULL, name = NULL) {
  role <- match.arg(role)
  if (!is.null(chat) && !inherits(chat, "Chat") && !is.function(chat))
    stop("`chat` must be a chat object from ellmer (such as ellmer::chat_anthropic()) ",
         "or a function that takes a system prompt and returns one.", call. = FALSE)
  if (!is.null(provider))
    provider <- match.arg(provider, c("claude", "openai", "ollama", "replay"))
  structure(list(role = role, name = name %||% role, provider = provider, model = model,
                 chat = chat, instructions = instructions,
                 ledger = crew_new_ledger()),
            class = "mv_agent")
}

#' @rdname mv_agent
#' @param ... agents from `mv_agent()`, at most one per role. A role left out
#'   gets an agent with the default provider; a missing reviewer falls back
#'   to the writer's model.
#' @param ask when the crew stops for a person: `"review"` (the default)
#'   stops after any stage that leaves open `review` or `block` flags,
#'   `"block"` only at open `block` flags, and `"always"` after every stage.
#' @param ask_stages stages where the crew always stops, whatever the flags
#'   say. By default a blueprint the designer drafted is always shown to a
#'   person. Human review (stage 2) always stops, because people fill in the
#'   review packet.
#' @param max_rounds the most times the writer revises flagged items (and
#'   the reviewer checks them again) before a person sees them.
#' @param budget_usd optional spending limit in US dollars for the whole
#'   crew. Before each request the crew adds up what its agents have spent
#'   (as reported by ellmer) and stops at the limit.
#' @param n items to write per blueprint cell and item type; defaults to
#'   enough to cover each cell's target (see [generate_items()]).
#' @param dir folder for the review packet; defaults to the working
#'   directory.
#' @return `mv_crew()` returns an object of class `mv_crew`.
#' @export
mv_crew <- function(..., ask = c("review", "block", "always"), ask_stages = "blueprint",
                    max_rounds = 2, budget_usd = NULL, n = NULL, dir = ".") {
  ask <- match.arg(ask)
  agents <- list(...)
  ok <- vapply(agents, inherits, logical(1), what = "mv_agent")
  if (!all(ok)) stop("Every agent must come from mv_agent().", call. = FALSE)
  roles <- vapply(agents, `[[`, "", "role")
  if (anyDuplicated(roles))
    stop("Give at most one agent per role; duplicated: ",
         paste(unique(roles[duplicated(roles)]), collapse = ", "), ".", call. = FALSE)
  names(agents) <- roles
  for (r in setdiff(crew_roles, roles)) {
    agents[[r]] <- if (r == "reviewer" && "writer" %in% roles) {
      a <- agents$writer
      a$role <- "reviewer"; a$name <- "reviewer"; a$instructions <- NULL
      a$ledger <- crew_new_ledger()
      a
    } else mv_agent(r)
  }
  if (!is.null(budget_usd) && (!is.numeric(budget_usd) || budget_usd <= 0))
    stop("`budget_usd` must be a positive number.", call. = FALSE)
  ask_stages <- match.arg(ask_stages, crew_stages, several.ok = TRUE)
  ledger <- crew_new_ledger()
  ledger$budget <- budget_usd
  for (r in crew_roles) agents[[r]]$crew_ledger <- ledger
  structure(c(agents[crew_roles],
              list(ask = ask, ask_stages = ask_stages, max_rounds = as.integer(max_rounds),
                   budget_usd = budget_usd, n = n, dir = dir, ledger = ledger)),
            class = "mv_crew")
}

#' @export
print.mv_agent <- function(x, ...) {
  cat(sprintf("<mv_agent> %s: %s\n", x$name, agent_label(x)))
  if (!is.null(x$instructions)) cat("  Extra instructions:", strtrim(x$instructions, 70), "\n")
  if (x$ledger$calls) cat(sprintf("  %d request(s)%s\n", x$ledger$calls, cost_text(x$ledger$cost)))
  invisible(x)
}

#' @export
print.mv_crew <- function(x, ...) {
  cat("<mv_crew>\n")
  for (r in crew_roles)
    cat(sprintf("  %-9s %s%s\n", r, agent_label(x[[r]]),
                if (x[[r]]$ledger$calls) sprintf(" (%d requests%s)", x[[r]]$ledger$calls,
                                                 cost_text(x[[r]]$ledger$cost)) else ""))
  cat(sprintf("Stops: %s; always at %s; up to %d revision round(s)%s\n",
              switch(x$ask, review = "at open review or block flags", block = "at open block flags",
                     always = "after every stage"),
              paste(c(x$ask_stages, "review"), collapse = ", "), x$max_rounds,
              if (is.null(x$budget_usd)) "" else sprintf("; budget $%.2f", x$budget_usd)))
  invisible(x)
}

# ---- Running a crew -----------------------------------------------------------

#' Run a crew through the pipeline, stopping at checkpoints
#'
#' `run_crew()` lets a crew from [mv_crew()] work through the pipeline's
#' early stages: Blueprint (0), item generation (1) and item review (2). After
#' each stage it runs the stage's checks and decides whether a person must
#' look first (see `ask` in [mv_crew()]). At a checkpoint it stops, prints
#' what the agents did and which flags are open, and returns the pipeline.
#' Record a decision with [decide()], which moves the crew on.
#'
#' In the item generation stage, the writer writes items, the reviewer checks
#' them, and the writer revises the items with `key_check`, `invalid_key`,
#' `distractor` or `rubric_incomplete` flags, up to `max_rounds` times, before
#' a person sees them. In the review stage, the reviewer screens the items
#' and the crew writes the review packet; people fill it in, and
#' `decide(p, "approve", reviews = "review-packet.csv")` reads it back.
#'
#' Everything the crew does goes through ordinary pipeline functions, so it
#' is in the pipeline's code (`p$code`), log and report, and [crew_log()]
#' lists which agent did what, with how many requests and at what cost.
#'
#' @param p a pipeline from [mv_pipeline()].
#' @param crew a crew from [mv_crew()]. When resuming, the pipeline's own
#'   crew is used.
#' @param brief for a pipeline without a blueprint: A plain-language
#'   description of the test, from which the designer drafts the blueprint.
#'   It should say what the test measures, for whom, and how scores will be
#'   used.
#' @param through the last stage to run: `"review"` (the default),
#'   `"generation"` or `"blueprint"`.
#' @param verbose logical; print each checkpoint.
#' @return The pipeline. While the crew waits for a person,
#'   `checkpoint(p)` shows why.
#' @seealso [decide()], [checkpoint()], [crew_log()]
#' @examples
#' \dontrun{
#' crew <- mv_crew(mv_agent("designer", provider = "claude"),
#'                 mv_agent("writer", provider = "ollama"),
#'                 mv_agent("reviewer", provider = "claude"), budget_usd = 5)
#' p <- run_crew(mv_pipeline("Grade 6 fractions"), crew,
#'               brief = "A 20-item multiple-choice quiz on adding and subtracting
#'                        fractions for grade 6, used to plan instruction.")
#' p <- decide(p, "approve", note = "Blueprint matches the curriculum")
#' p <- decide(p, "edit", drop = "G007", note = "Too close to G003")
#' p <- decide(p, "approve", reviews = "review-packet.csv")
#' crew_log(p)
#' }
#' @export
run_crew <- function(p, crew = NULL, brief = NULL, through = c("review", "generation", "blueprint"),
                     verbose = interactive()) {
  check_pipeline(p)
  through <- match.arg(through)
  if (!is.null(crew)) {
    if (!inherits(crew, "mv_crew")) stop("`crew` must come from mv_crew().", call. = FALSE)
    if (is.null(p$crew)) p$code <- c(p$code, crew_code_comment(crew))
    p$crew <- crew
  }
  if (is.null(p$crew)) stop("Give a crew from mv_crew().", call. = FALSE)
  st <- p$crew_state %||% list(status = "running", done = character(0))
  if (identical(st$status, "waiting"))
    stop(sprintf("The crew is waiting for a decision at %s. See checkpoint(p), then use decide().",
                 stage_label(st$stage)), call. = FALSE)
  if (!is.null(brief)) st$brief <- brief
  st$through <- through
  st$status <- "running"
  p$crew_state <- st
  todo <- crew_stages[seq_len(match(through, crew_stages))]
  for (s in setdiff(todo, st$done)) {
    p <- crew_run_stage(p, s)
    cp <- crew_needs_person(p, s)
    if (!is.null(cp)) {
      p$crew_state$status <- "waiting"
      p$crew_state$stage <- s
      p$crew_state$kind <- cp$kind
      p$crew_state$reason <- cp$reason
      p$crew_state$recommend <- cp$recommend
      p <- crew_add_log(p, s, "crew", "checkpoint", paste0(cp$reason, " Recommended: ", cp$recommend))
      if (verbose) print(checkpoint(p))
      return(invisible(p))
    }
    p$crew_state$done <- union(p$crew_state$done, s)
    p <- crew_add_log(p, s, "crew", "passed", "No checkpoint needed under the crew's rules.")
  }
  p$crew_state$status <- "done"
  p <- crew_add_log(p, through, "crew", "finished",
                    sprintf("Ran through %s.", stage_label(through)))
  if (verbose) message(sprintf("The crew finished %s. See crew_log(p).", stage_label(through)))
  invisible(p)
}

#' Record a decision at a crew checkpoint
#'
#' `decide()` is how a person moves a crew past a checkpoint. Each decision
#' is recorded in the pipeline's log next to what the crew recommended.
#'
#' * `"approve"`: Accept the stage's work. Open `info` and `review` flags of
#'   the stage are acknowledged with [acknowledge()]; open `block` flags are
#'   overridden with [override()], which needs a `note` that says why it is
#'   safe to continue. At the review checkpoint, pass the completed review
#'   packet as `reviews` (read with [read_reviews()]); the crew then stops
#'   again to show the reviewers' flags.
#' * `"edit"`: You changed the stage's work, for example with
#'   [set_blueprint()] or [add_items()] before calling `decide()`, or by
#'   rejecting items with `drop`. The crew runs the stage again (writing
#'   items for cells that are now short, revising flagged items) and stops
#'   again if needed.
#' * `"stop"`: End the run. The pipeline keeps everything done so far, and
#'   you can continue by hand with the pipeline functions.
#'
#' @param p a pipeline waiting at a crew checkpoint (see [run_crew()]).
#' @param action `"approve"`, `"edit"` or `"stop"`.
#' @param note the reason for the decision, kept in the log and the report.
#' @param drop for `"edit"`: Ids of items to reject (see [reject_items()]).
#' @param reviews for `"approve"` at the review checkpoint: The completed
#'   review packet (a path or a data frame), passed to [read_reviews()].
#' @param resume logical; let the crew carry on after the decision.
#' @param verbose logical; print the next checkpoint.
#' @return The pipeline.
#' @rdname decide
#' @export
decide <- function(p, action = c("approve", "edit", "stop"), note = "", drop = NULL,
                   reviews = NULL, resume = TRUE, verbose = interactive()) {
  check_pipeline(p)
  action <- match.arg(action)
  st <- p$crew_state
  if (is.null(st) || !identical(st$status, "waiting"))
    stop("The pipeline is not waiting at a crew checkpoint; see run_crew().", call. = FALSE)
  s <- st$stage
  open <- p$flags[p$flags$stage == s & p$flags$status == "open", , drop = FALSE]
  if (action == "approve") {
    if (identical(st$kind, "reviews")) {
      if (is.null(reviews) && is.null(p$reviews))
        stop("The crew is waiting for human reviews. Pass the completed packet as `reviews`.",
             call. = FALSE)
      if (!is.null(reviews)) p <- crew_call(p, bquote(read_reviews(p, .(reviews))))
      p <- crew_add_log(p, s, "person", "approve",
                        crew_decision_text("read the reviews", st$recommend, note))
      p$crew_state$status <- "running"
      return(if (resume) run_crew(p, through = st$through, verbose = verbose) else p)
    }
    blocks <- open$id[open$level == "block"]
    others <- open$id[open$level != "block"]
    if (length(blocks) && !nzchar(trimws(note)))
      stop(sprintf("Flag(s) %s are block flags; approving them needs a `note` that says why it is safe to continue.",
                   paste0("#", blocks, collapse = ", ")), call. = FALSE)
    why <- if (nzchar(note)) paste("Approved at crew checkpoint:", note) else
      "Approved at crew checkpoint"
    if (length(others)) p <- crew_call(p, bquote(acknowledge(p, id = .(others), note = .(why))))
    if (length(blocks)) p <- crew_call(p, bquote(override(p, id = .(blocks), note = .(why))))
    p$crew_state$done <- union(p$crew_state$done, s)
  }
  if (action == "edit") {
    if (length(drop)) p <- crew_call(p, bquote(reject_items(p, .(drop), note = .(note))))
  }
  p <- crew_add_log(p, s, "person", action, crew_decision_text(
    switch(action, approve = sprintf("approved (%d flag(s) decided)", nrow(open)),
           edit = if (length(drop)) sprintf("edited; rejected %s", paste(drop, collapse = ", "))
                  else "edited", stop = "stopped the run"),
    st$recommend, note))
  p <- log_event(p, "crew decision", sprintf("%s at %s%s", action, stage_label(s),
                                             if (nzchar(note)) paste0(": ", note) else ""))
  if (action == "stop") {
    p$crew_state$status <- "stopped"
    if (verbose) message("The crew stopped. Continue by hand with the pipeline functions.")
    return(p)
  }
  p$crew_state$status <- "running"
  if (resume) run_crew(p, through = st$through, verbose = verbose) else p
}

#' @rdname decide
#' @return `checkpoint()` returns an object of class `mv_checkpoint` (a list
#'   with the stage, why the crew stopped, what it recommends, the open flags
#'   and what the agents proposed), or `NULL` when the crew is not waiting.
#' @export
checkpoint <- function(p) {
  check_pipeline(p)
  st <- p$crew_state
  if (is.null(st) || !identical(st$status, "waiting")) return(NULL)
  s <- st$stage
  open <- flags(p, stage = s)
  proposal <- switch(s,
    blueprint = p$blueprint$cells,
    generation = if (!is.null(p$items))
      as_tbl(p$items[p$items$status != "rejected",
                     c("id", "cell", "type", "stem", "key", "key_check", "source")]),
    review = if (!is.null(p$items))
      as_tbl(p$items[p$items$status != "rejected", c("id", "cell", "stem", "ai_screen", "status")]))
  structure(list(stage = s, label = stage_label(s), kind = st$kind, reason = st$reason,
                 recommend = st$recommend, flags = open, proposal = proposal,
                 packet = st$packet),
            class = "mv_checkpoint")
}

#' @export
print.mv_checkpoint <- function(x, ...) {
  cat(sprintf("== Crew checkpoint: %s ==\n", x$label))
  cat(x$reason, "\n")
  cat("Recommended:", x$recommend, "\n")
  if (x$stage == "blueprint" && !is.null(x$proposal)) {
    cat("\nThe designer's blueprint cells:\n")
    pr <- as.data.frame(x$proposal)
    for (i in seq_len(nrow(pr))) cat(sprintf("  %-40s %s items\n", strtrim(pr$cell[i], 40), pr$n[i]))
  }
  if (x$stage == "generation" && !is.null(x$proposal))
    cat(sprintf("\n%d item(s) in the pool.\n", nrow(x$proposal)))
  if (nrow(x$flags)) {
    cat(sprintf("\nOpen flags (%s):\n", flag_counts(x$flags)))
    f <- utils::head(as.data.frame(x$flags), 12L)
    cat(sprintf("  #%d [%s] %s: %s (%s)\n", f$id, f$level, f$check, f$target, f$value), sep = "")
    if (nrow(x$flags) > 12L) cat(sprintf("  ... and %d more\n", nrow(x$flags) - 12L))
  }
  cat("\nNext: ", switch(x$kind %||% "flags",
    reviews = sprintf("Have reviewers fill in %s, then decide(p, \"approve\", reviews = \"%s\").",
                      x$packet %||% "the review packet", x$packet %||% "review-packet.csv"),
    "decide(p, \"approve\"), decide(p, \"edit\", drop = ...) or decide(p, \"stop\")."), "\n",
    sep = "")
  invisible(x)
}

#' What each agent of a crew did
#'
#' @param p a pipeline that a crew has worked on (see [run_crew()]).
#' @return A tibble with one row per event: `time`, `stage`, `who` (an agent,
#'   `"crew"` or `"person"`), `action`, `detail`, `requests` (model requests
#'   the agent made in that step) and `cost_usd` (as reported by ellmer; `NA`
#'   when unknown).
#' @seealso [run_crew()], [decide()]
#' @export
crew_log <- function(p) {
  check_pipeline(p)
  as_tbl(p$crew_log %||% crew_empty_log())
}

# ---- Stages -------------------------------------------------------------------

crew_run_stage <- function(p, s) {
  before <- crew_usage(p$crew)
  p <- switch(s, blueprint = crew_blueprint(p), generation = crew_generation(p),
              review = crew_review(p))
  after <- crew_usage(p$crew)
  for (r in crew_roles) {
    d_calls <- after$calls[[r]] - before$calls[[r]]
    if (d_calls > 0)
      p <- crew_add_log(p, s, p$crew[[r]]$name, "requests",
                        sprintf("%d request(s) to %s", d_calls, agent_label(p$crew[[r]])),
                        requests = d_calls, cost = after$cost[[r]] - before$cost[[r]])
  }
  p
}

crew_blueprint <- function(p) {
  if (!is.null(p$blueprint)) return(p)
  brief <- p$crew_state$brief
  if (is.null(brief) || !nzchar(brief))
    stop("The pipeline has no blueprint. Give the crew a `brief` describing the test, ",
         "or set one with set_blueprint().", call. = FALSE)
  agent <- p$crew$designer
  bp <- llm_design_blueprint(agent, brief)
  cells <- bp$cells
  if (!is.data.frame(cells)) cells <- do.call(rbind, lapply(cells, as.data.frame))
  cog <- as.character(cells$cognitive %||% rep(NA_character_, nrow(cells)))
  cog[!nzchar(trimws(cog %|NA|% ""))] <- NA_character_
  cells_call <- if (all(is.na(cog)))
    as.call(list(as.name("data.frame"), content = as.character(cells$content),
                 n = as.integer(cells$n)))
  else as.call(list(as.name("data.frame"), content = as.character(cells$content),
                    cognitive = cog, n = as.integer(cells$n)))
  types <- intersect(tolower(as.character(unlist(bp$item_types))), c("mc", "open"))
  if (!length(types)) types <- "mc"
  args <- list(quote(set_blueprint), quote(p), cells = cells_call,
               construct = crew_str(bp$construct), use = crew_str(bp$use), item_types = types,
               population = crew_str(bp$population))
  rel <- suppressWarnings(as.numeric(bp$reliability))
  if (length(rel) == 1L && !is.na(rel) && rel > 0 && rel < 1) args$reliability <- rel
  gl <- suppressWarnings(as.numeric(bp$grade_level))
  if (length(gl) == 1L && !is.na(gl) && gl > 0) args$grade_level <- gl
  args <- args[!vapply(args, is.null, logical(1))]
  p <- crew_call(p, as.call(args))
  crew_add_log(p, "blueprint", agent$name, "proposed",
               sprintf("Blueprint with %d cells and %d items from the brief",
                       nrow(p$blueprint$cells), p$blueprint$length))
}

crew_generation <- function(p) {
  if (is.null(p$blueprint))
    stop("Item generation needs a blueprint; run the blueprint stage first.", call. = FALSE)
  crew <- p$crew
  short <- p$flags$stage == "generation" & p$flags$check == "coverage" & p$flags$status == "open"
  if (is.null(p$items) || any(short)) {
    n0 <- if (is.null(p$items)) 0L else nrow(p$items)
    cells <- if (!is.null(p$items)) p$flags$target[short]
    cl <- quote(generate_items(p, provider = crew$writer, verify = FALSE))
    if (!is.null(crew$n)) cl$n <- crew$n
    if (!is.null(cells)) cl$cells <- cells
    p <- crew_call(p, cl)
    new <- utils::tail(p$items$id, nrow(p$items) - n0)
    if (length(new)) {
      p <- crew_add_log(p, "generation", crew$writer$name, "wrote",
                        sprintf("%d item(s): %s", length(new), crew_ids(new)))
      mc <- new[p$items$type[match(new, p$items$id)] == "mc"]
      if (length(mc)) {
        p <- crew_call(p, bquote(verify_items(p, ids = .(mc), provider = crew$reviewer)))
        dis <- mc[p$items$key_check[match(mc, p$items$id)] %in% "disagree"]
        p <- crew_add_log(p, "generation", crew$reviewer$name, "checked",
                          sprintf("%d item(s) answered without the key; %d disagree", length(mc),
                                  length(dis)))
      }
    }
  }
  # Revision rounds count per item over the whole stage, so an edit at a
  # checkpoint does not send items already revised back for more rounds.
  # Items flagged only for weak distractors get one round: Reviewer models
  # often keep calling distractors implausible, so a person decides after that.
  for (round in seq_len(crew$max_rounds)) {
    ids <- crew_revisable(p)
    if (!length(ids)) break
    p <- crew_call(p, bquote(revise_items(p, ids = .(ids), provider = crew$writer,
                                          verifier = crew$reviewer)))
    done <- p$crew_state$revisions %||% integer(0)
    done[ids] <- (done[ids] %|NA|% 0L) + 1L
    p$crew_state$revisions <- done
    left <- intersect(ids, revisable_items(p))
    p <- crew_add_log(p, "generation", crew$writer$name, "revised",
                      sprintf("Round %d: %d flagged item(s) revised; %d still flagged", round,
                              length(ids), length(left)))
  }
  p
}

crew_revisable <- function(p) {
  ids <- revisable_items(p)
  if (!length(ids)) return(ids)
  done <- p$crew_state$revisions %||% integer(0)
  n <- unname(done[ids]); n[is.na(n)] <- 0L
  f <- p$flags[p$flags$stage == "generation" & p$flags$status == "open", , drop = FALSE]
  distractor_only <- vapply(ids, function(i) all(f$check[f$target == i] %in% c("distractor", "readability")), TRUE)
  limit <- ifelse(distractor_only, min(1L, p$crew$max_rounds), p$crew$max_rounds)
  ids[n < limit]
}

crew_review <- function(p) {
  if (is.null(p$items)) stop("Item review needs items; run item generation first.", call. = FALSE)
  if (!is.null(p$reviews)) return(p)
  if (!is.null(p$crew_state$packet) && file.exists(p$crew_state$packet)) return(p)
  file <- file.path(p$crew$dir, "review-packet.csv")
  p <- crew_call(p, bquote(review_packet(p, file = .(file), ai_screen = TRUE,
                                         provider = crew$reviewer)))
  p$crew_state$packet <- file
  n_conc <- sum(nzchar(p$items$ai_screen %|NA|% ""))
  crew_add_log(p, "review", p$crew$reviewer$name, "screened",
               sprintf("%d item(s) screened; %d with a concern; packet at %s",
                       sum(p$items$status != "rejected"), n_conc, file))
}

# Does a person need to look at this stage? NULL if not, else why.
crew_needs_person <- function(p, s) {
  crew <- p$crew
  open <- p$flags[p$flags$stage == s & p$flags$status == "open", , drop = FALSE]
  n_block <- sum(open$level == "block")
  n_review <- sum(open$level == "review")
  recommend <- if (n_block) sprintf("Edit: %d block flag(s) remain; fix or reject those items, or override with a reason.", n_block)
    else if (n_review) sprintf("Approve after reading the %d review flag(s).", n_review)
    else "Approve: no review or block flags are open."
  if (s == "review" && is.null(p$reviews))
    return(list(kind = "reviews", recommend = "Send the packet to at least two reviewers.",
                reason = "Items need human content and sensitivity review before field testing. The reviewer agent's screen is in the packet's ai_screen column."))
  why <- character(0)
  if (crew$ask == "always") why <- "The crew stops after every stage."
  if (s %in% crew$ask_stages && !(s == "blueprint" && !crew_made(p, "blueprint")))
    why <- c(why, sprintf("%s always needs a person's approval.", stage_label(s)))
  if (crew$ask %in% c("review", "always") && (n_block + n_review))
    why <- c(why, sprintf("%s left open flags: %s.", stage_label(s), flag_counts(open)))
  if (crew$ask == "block" && n_block)
    why <- c(why, sprintf("%s left %d open block flag(s).", stage_label(s), n_block))
  if (!length(why)) return(NULL)
  list(kind = "flags", reason = paste(why, collapse = " "), recommend = recommend)
}

crew_made <- function(p, s) {
  lg <- p$crew_log
  !is.null(lg) && any(lg$stage == s & lg$action == "proposed")
}

# ---- Helpers --------------------------------------------------------------------

# Evaluate a pipeline call with `p` and `crew` in scope, so the pipeline's
# code shows e.g. generate_items(p, provider = crew$writer).
crew_call <- function(p, cl) {
  env <- new.env(parent = asNamespace("mirtverse"))
  env$p <- p
  env$crew <- p$crew
  out <- eval(cl, env)
  out$crew <- p$crew
  out$crew_state <- p$crew_state
  out$crew_log <- p$crew_log
  out
}

crew_new_ledger <- function() {
  e <- new.env(parent = emptyenv())
  e$calls <- 0L
  e$cost <- 0
  e
}

crew_usage <- function(crew) {
  list(calls = lapply(stats::setNames(crew_roles, crew_roles), function(r) crew[[r]]$ledger$calls),
       cost = lapply(stats::setNames(crew_roles, crew_roles), function(r) crew[[r]]$ledger$cost))
}

crew_empty_log <- function() {
  data.frame(time = character(0), stage = character(0), who = character(0),
             action = character(0), detail = character(0), requests = integer(0),
             cost_usd = numeric(0), stringsAsFactors = FALSE)
}

crew_add_log <- function(p, stage, who, action, detail, requests = NA_integer_, cost = NA_real_) {
  row <- data.frame(time = format(Sys.time(), "%Y-%m-%d %H:%M:%S"), stage = stage, who = who,
                    action = action, detail = detail, requests = as.integer(requests),
                    cost_usd = as.numeric(cost), stringsAsFactors = FALSE)
  p$crew_log <- rbind(p$crew_log %||% crew_empty_log(), row)
  p
}

crew_decision_text <- function(what, recommend, note) {
  paste0(toupper(substr(what, 1, 1)), substring(what, 2), ". The crew recommended: ",
         recommend %||% "nothing", if (nzchar(note)) paste0(" Note: ", note) else "")
}

crew_code_comment <- function(crew) {
  c("# Agent crew (run_crew()):",
    sprintf("#   %s: %s", crew_roles, vapply(crew_roles, function(r) agent_label(crew[[r]]), "")))
}

crew_ids <- function(ids) {
  if (length(ids) <= 6L) paste(ids, collapse = ", ") else
    paste0(paste(utils::head(ids, 5L), collapse = ", "), sprintf(" and %d more", length(ids) - 5L))
}

crew_str <- function(x) {
  x <- as.character(unlist(x))
  if (!length(x) || is.na(x[1]) || !nzchar(trimws(x[1]))) NULL else trimws(x[1])
}

`%|NA|%` <- function(x, y) ifelse(is.na(x), y, x)

cost_text <- function(cost) if (is.na(cost) || cost <= 0) "" else sprintf(", $%.4f", cost)

agent_label <- function(agent) {
  role <- agent$name %||% agent$role
  if (!is.null(agent$chat)) {
    if (inherits(agent$chat, "Chat")) {
      prov <- tryCatch(agent$chat$get_provider()@name, error = function(e) "ellmer chat")
      mdl <- tryCatch(agent$chat$get_model(), error = function(e) NULL)
      return(paste(c(prov, mdl), collapse = " "))
    }
    return("custom chat")
  }
  prov <- tryCatch(ask_provider(agent$provider), error = function(e) agent$provider %||% "default")
  if (identical(prov, "replay")) return("Recorded answers (replay)")
  if (identical(prov, "rules")) return("no language model set up (run mv_ask_setup())")
  mdl <- tryCatch(ask_model(prov, agent$model), error = function(e) agent$model)
  provider_label(prov, mdl)
}

# A chat for one request of an agent: Its own model with the given system
# prompt, wrapped so the crew can count requests, add up cost and keep to the
# budget.
agent_chat <- function(agent, system_prompt) {
  sp <- if (is.null(agent$instructions)) system_prompt else
    paste0(system_prompt, "\n\nFurther instructions for you:\n", agent$instructions)
  inner <- if (inherits(agent$chat, "Chat")) {
    ch <- agent$chat$clone()
    ch$set_turns(list())
    ch$set_system_prompt(sp)
    ch
  } else if (is.function(agent$chat)) {
    agent$chat(sp)
  } else {
    prov <- ask_provider(agent$provider)
    if (prov == "rules")
      stop(sprintf("The %s agent has no language model; give it a provider or run mv_ask_setup().",
                   agent$name), call. = FALSE)
    make_chat(prov, ask_model(prov, agent$model), sp)
  }
  run <- function(fun, ...) {
    crew_budget_check(agent)
    before <- agent_cost(inner)
    res <- inner[[fun]](...)
    spent <- agent_cost(inner) - before
    agent$ledger$calls <- agent$ledger$calls + 1L
    if (!is.na(spent)) {
      agent$ledger$cost <- agent$ledger$cost + spent
      if (!is.null(agent$crew_ledger)) agent$crew_ledger$cost <- agent$crew_ledger$cost + spent
    }
    res
  }
  list(chat = function(prompt, ...) run("chat", prompt, ...),
       chat_structured = function(prompt, ...) run("chat_structured", prompt, ...))
}

agent_cost <- function(chat) {
  f <- tryCatch(chat$get_cost, error = function(e) NULL)
  if (!is.function(f)) return(NA_real_)
  out <- tryCatch(suppressWarnings(as.numeric(f())), error = function(e) NA_real_)
  if (!length(out)) NA_real_ else out[1]
}

crew_budget_check <- function(agent) {
  led <- agent$crew_ledger
  if (is.null(led) || is.null(led$budget)) return(invisible())
  if (led$cost >= led$budget)
    stop(sprintf("The crew reached its budget of $%.2f (spent $%.2f). Raise budget_usd in mv_crew() to continue.",
                 led$budget, led$cost), call. = FALSE)
  invisible()
}

designer_prompt <- function() paste(
  "You are an experienced assessment designer. From a short brief, draft a test blueprint.",
  "State the construct in one sentence, the intended use of the scores, and the test takers.",
  "Split the content into 3 to 8 content cells that cover the construct without overlap, each with a target number of items; optionally give a cognitive level per cell (for example recall, application, analysis).",
  "Choose item types: 'mc' (multiple choice) and/or 'open' (open-ended).",
  "Give a target reliability that fits the score use (higher for high-stakes decisions).",
  "Use only what the brief states or clearly implies; do not invent facts about the program.",
  sep = "\n")

llm_design_blueprint <- function(agent, brief) {
  chat <- make_chat(agent, NULL, designer_prompt())
  chat$chat_structured(paste("Brief:", brief), type = ellmer::type_object(
    construct = ellmer::type_string("One sentence: what the test measures."),
    use = ellmer::type_string("How the scores will be used."),
    population = ellmer::type_string("Who takes the test."),
    item_types = ellmer::type_array(ellmer::type_string(), "Item types: 'mc' and/or 'open'."),
    reliability = ellmer::type_number("Target reliability between 0 and 1."),
    grade_level = ellmer::type_number("Target reading grade level, or 0 if not relevant.",
                                      required = FALSE),
    cells = ellmer::type_array(ellmer::type_object(
      content = ellmer::type_string("Content area."),
      cognitive = ellmer::type_string("Cognitive level, or an empty string.", required = FALSE),
      n = ellmer::type_integer("Target number of items on a form.")),
      "The content cells.")), echo = "none")
}

# ---- Shared tool registry --------------------------------------------------------

#' mirtverse analysis tools for any ellmer chat
#'
#' Returns the analysis tools of the mirtverse agent ([mv_agent_server()]) as
#' ellmer tools, so any chat from ellmer (Claude, OpenAI, Gemini, a local
#' Ollama model, and others) can fit IRT models, check items and DIF, score
#' people, draw plots and write reports on the data in a project folder. The
#' same tools serve the MCP server, so an analysis gives the same results
#' whichever client runs it. Register them with `chat$register_tools()`.
#'
#' The numbers come from mirtverse, not from the model: A tool runs the
#' analysis in R and returns its results as text. Plots are saved in the
#' project's `mirtverse-output` folder.
#'
#' @param project the project folder that holds the data; outputs go to its
#'   `mirtverse-output` subfolder.
#' @param allow_run logical; include `run_r`, which lets the model run any R
#'   code in this R session. Off by default.
#' @param tools optional names of the tools to return (default all).
#' @return A list of ellmer tool definitions. The R code of every step is
#'   kept; the `save_script` tool writes it to a file.
#' @seealso [mv_agent_server()] for the same tools over MCP.
#' @examples
#' \dontrun{
#' chat <- ellmer::chat_openai(model = "gpt-5.6")
#' chat$register_tools(mv_tools("~/projects/math-test"))
#' chat$chat("Fit a model to exam.csv and tell me which items need attention.")
#' }
#' @export
mv_tools <- function(project = ".", allow_run = FALSE, tools = NULL) {
  if (!requireNamespace("ellmer", quietly = TRUE))
    stop("mv_tools() needs the ellmer package: install.packages(\"ellmer\").", call. = FALSE)
  ctx <- mcp_context(project, allow_run = allow_run, mode = "analysis")
  defs <- mcp_mode_tools(ctx)
  if (!allow_run) defs <- Filter(function(t) t$name != "run_r", defs)
  if (!is.null(tools)) {
    bad <- setdiff(tools, vapply(defs, `[[`, "", "name"))
    if (length(bad)) stop("Unknown tool(s): ", paste(bad, collapse = ", "), call. = FALSE)
    defs <- Filter(function(t) t$name %in% tools, defs)
  }
  lapply(defs, mv_ellmer_tool, ctx = ctx)
}

mv_ellmer_tool <- function(def, ctx) {
  props <- def$inputSchema$properties
  req <- unlist(def$inputSchema$required)
  args <- lapply(names(props), function(nm) json_to_type(props[[nm]], nm %in% req))
  names(args) <- names(props)
  fun <- tool_function(def$name, names(props), ctx)
  ellmer::tool(fun, description = def$description, arguments = args, name = def$name,
               annotations = ellmer::tool_annotations(title = def$title,
                                                      read_only_hint = isTRUE(def$read_only)))
}

json_to_type <- function(s, required) {
  d <- s$description
  switch(s$type,
    string = if (length(s$enum)) ellmer::type_enum(unlist(s$enum), d, required = required)
             else ellmer::type_string(d, required = required),
    integer = ellmer::type_integer(d, required = required),
    number = ellmer::type_number(d, required = required),
    boolean = ellmer::type_boolean(d, required = required),
    array = ellmer::type_array(json_to_type(s$items, TRUE), d, required = required),
    ellmer::type_string(d, required = required))
}

# A function with one formal per tool argument (default NULL) that runs the
# tool like the MCP server does and returns its text.
tool_function <- function(name, arg_names, ctx) {
  .mv_tool <- name
  .mv_args <- arg_names
  .mv_ctx <- ctx
  f <- function() {
    args <- mget(.mv_args, envir = environment())
    args <- args[!vapply(args, is.null, logical(1))]
    res <- mcp_call_tool(list(name = .mv_tool, arguments = args), .mv_ctx)
    text <- paste(vapply(Filter(function(x) identical(x$type, "text"), res$content),
                         `[[`, "", "text"), collapse = "\n")
    if (isTRUE(res$isError)) stop(text, call. = FALSE)
    text
  }
  formals(f) <- stats::setNames(rep(list(NULL), length(arg_names)), arg_names)
  f
}
