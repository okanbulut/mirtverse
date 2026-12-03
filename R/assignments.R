# Course assignments that mark themselves: Per-group datasets, per-group
# answer keys, answer sheets and automatic marking.

#' Define an assignment question
#'
#' Describes one question of an assignment that [assignment_key()] can answer
#' for each group's data and [assignment_mark()] can mark.
#'
#' Four types are available:
#'
#' * `"number"`: A single number, marked correct when it is within `tol` of
#'   the key.
#' * `"choice"`: One answer, such as an item name or a model. The key can hold
#'   several acceptable answers. Marked correct when the answer matches one of
#'   them, ignoring case and spaces at either end.
#' * `"set"`: Several answers, such as all flagged items. Students separate
#'   them with commas or semicolons. Each right answer earns its share of the
#'   points and each wrong one takes a share away, with a floor of zero.
#' * `"text"`: A written answer that you mark by hand. It has no key, and its
#'   mark comes from the `written` argument of [assignment_mark()].
#'
#' @param id a short question id, such as `"Q4"` or `"A1_alpha"`.
#' @param answer a function that takes one group's data and returns the
#'   correct answer. Not used for `"text"` questions.
#' @param type `"number"`, `"choice"`, `"set"` or `"text"`.
#' @param points the points the question is worth.
#' @param tol for `"number"` questions, the largest difference from the key
#'   that still counts as correct.
#' @param prompt optional question text, shown on the answer sheet.
#' @return An object of class `assignment_question`.
#' @seealso [assignment_data()], [assignment_key()], [assignment_sheet()],
#'   [assignment_mark()].
#' @examples
#' q <- assignment_question("alpha", function(d) ctt_reliability(d)$alpha,
#'                          points = 1, tol = 0.01, prompt = "Coefficient alpha (2 decimals)")
#' q
#' @export
assignment_question <- function(id, answer = NULL, type = c("number", "choice", "set", "text"),
                                points = 1, tol = 0.01, prompt = NULL) {
  type <- match.arg(type)
  if (!is.character(id) || length(id) != 1 || !nzchar(id))
    stop("`id` must be a single, non-empty name.", call. = FALSE)
  if (type != "text" && !is.function(answer))
    stop("`answer` must be a function of one group's data.", call. = FALSE)
  if (!is.numeric(points) || length(points) != 1 || points < 0)
    stop("`points` must be one non-negative number.", call. = FALSE)
  if (type == "number" && (!is.numeric(tol) || length(tol) != 1 || tol < 0))
    stop("`tol` must be one non-negative number.", call. = FALSE)
  structure(list(id = id, answer = if (type == "text") NULL else answer, type = type,
                 points = points, tol = if (type == "number") tol else NA_real_,
                 prompt = if (is.null(prompt)) "" else prompt),
            class = "assignment_question")
}

#' @export
print.assignment_question <- function(x, ...) {
  cat(sprintf("<assignment question %s: %s, %s point%s%s>\n", x$id, x$type, fmt_pts(x$points),
              if (x$points == 1) "" else "s",
              if (x$type == "number") sprintf(", tolerance %s", format(x$tol)) else ""))
  if (nzchar(x$prompt)) cat(x$prompt, "\n")
  invisible(x)
}

fmt_pts <- function(p) format(p, trim = TRUE, drop0trailing = TRUE)

as_questions <- function(questions) {
  if (inherits(questions, "assignment_question")) questions <- list(questions)
  if (!is.list(questions) || !length(questions) ||
      !all(vapply(questions, inherits, logical(1), "assignment_question")))
    stop("`questions` must be a list of assignment_question() objects.", call. = FALSE)
  ids <- vapply(questions, `[[`, "", "id")
  if (anyDuplicated(ids)) stop(sprintf("Question ids must be unique: %s is repeated.",
                                       ids[anyDuplicated(ids)]), call. = FALSE)
  stats::setNames(questions, ids)
}

#' Make a dataset for each group
#'
#' Draws a different random subsample of `data` for each group, so that
#' every group runs the same analysis on its own data and gets its own
#' answers. The draws are reproducible: The same `seed` always gives every
#' group the same rows.
#'
#' @param data a data frame with one row per person.
#' @param groups the number of groups, or a character vector of group names.
#'   Numbers become names such as `"group01"`.
#' @param size the share of rows each group gets (between 0 and 1), or a
#'   whole number of rows.
#' @param seed a random seed. Keep it private: With the seed and the full
#'   data, anyone can rebuild the keys.
#' @param dir optional folder. When given, each dataset is written there as
#'   `<group>.csv`.
#' @return A named list with one data frame per group, invisibly when `dir`
#'   is given.
#' @examples
#' sets <- assignment_data(nfc, groups = 3, size = 0.8, seed = 507)
#' sapply(sets, nrow)
#' @export
assignment_data <- function(data, groups, size = 0.8, seed = 507, dir = NULL) {
  if (is.matrix(data)) data <- as.data.frame(data)
  if (!is.data.frame(data)) stop("`data` must be a data frame.", call. = FALSE)
  data <- as.data.frame(data)
  if (is.numeric(groups) && length(groups) == 1) {
    if (groups < 1 || groups != round(groups)) stop("`groups` must be a whole number of at least 1.",
                                                    call. = FALSE)
    groups <- sprintf("group%02d", seq_len(groups))
  }
  groups <- as.character(groups)
  if (!length(groups) || anyDuplicated(groups) || any(!nzchar(groups)))
    stop("`groups` must be distinct, non-empty names.", call. = FALSE)
  n <- nrow(data)
  m <- if (size > 0 && size <= 1) round(size * n) else as.integer(size)
  if (is.na(m) || m < 2 || m > n)
    stop(sprintf("`size` gives %s rows, but each group needs between 2 and %d.", m, n), call. = FALSE)
  out <- lapply(seq_along(groups), function(g) {
    rows <- with_seed(seed + g, sort(sample.int(n, m)))
    d <- data[rows, , drop = FALSE]
    rownames(d) <- NULL
    d
  })
  names(out) <- groups
  if (!is.null(dir)) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
    for (g in groups) utils::write.csv(out[[g]], file.path(dir, paste0(g, ".csv")), row.names = FALSE)
    return(invisible(out))
  }
  out
}

with_seed <- function(seed, expr) {
  old <- if (exists(".Random.seed", envir = globalenv())) get(".Random.seed", envir = globalenv())
  on.exit(if (is.null(old)) rm(".Random.seed", envir = globalenv())
          else assign(".Random.seed", old, envir = globalenv()))
  set.seed(seed)
  expr
}

#' Answer key for each group
#'
#' Runs every question's `answer` function on every group's dataset, so each
#' group is marked against the answers its own data give.
#'
#' @param datasets a named list of data frames, usually from
#'   [assignment_data()].
#' @param questions a list of [assignment_question()] objects.
#' @param file optional CSV file to save the key to. Keep it private.
#' @return An `assignment_key` tibble with one row per group and question:
#'   `group`, `id`, `type`, `points`, `tol` and `key` (the answers as text;
#'   a set or several acceptable answers are separated by `"; "`). The
#'   questions are kept in the `questions` attribute.
#' @examples
#' qs <- list(
#'   assignment_question("alpha", function(d) ctt_reliability(d)$alpha, tol = 0.01),
#'   assignment_question("hardest", function(d) {
#'     it <- ctt_items(d)$table
#'     it$item[which.min(it$difficulty)]
#'   }, type = "choice"))
#' sets <- assignment_data(nfc[, sprintf("nfc%02d", 1:16)], groups = 2, seed = 1)
#' assignment_key(sets, qs)
#' @export
assignment_key <- function(datasets, questions, file = NULL) {
  questions <- as_questions(questions)
  if (is.data.frame(datasets)) datasets <- list(group01 = datasets)
  if (!is.list(datasets) || is.null(names(datasets)) || any(!nzchar(names(datasets))))
    stop("`datasets` must be a named list of data frames, as from assignment_data().", call. = FALSE)
  rows <- lapply(names(datasets), function(g) {
    lapply(questions, function(q) {
      key <- if (q$type == "text") NA_character_ else {
        v <- tryCatch(q$answer(datasets[[g]]), error = function(e)
          stop(sprintf("Question %s failed for %s: %s", q$id, g, conditionMessage(e)), call. = FALSE))
        key_text(v, q)
      }
      tibble::tibble(group = g, id = q$id, type = q$type, points = q$points, tol = q$tol, key = key)
    })
  })
  out <- do.call(rbind, unlist(rows, recursive = FALSE))
  attr(out, "questions") <- questions
  class(out) <- c("assignment_key", class(out))
  if (!is.null(file)) utils::write.csv(as.data.frame(out), file, row.names = FALSE)
  out
}

key_text <- function(v, q) {
  if (q$type == "number") {
    v <- suppressWarnings(as.numeric(v))
    if (length(v) != 1 || is.na(v))
      stop(sprintf("Question %s must return one number.", q$id), call. = FALSE)
    return(format(signif(v, 10), scientific = FALSE, trim = TRUE))
  }
  v <- unique(trimws(as.character(unlist(v))))
  v <- v[!is.na(v) & nzchar(v)]
  if (q$type == "choice" && !length(v))
    stop(sprintf("Question %s returned no answer.", q$id), call. = FALSE)
  paste(v, collapse = "; ")
}

#' @export
print.assignment_key <- function(x, ...) {
  qs <- attr(x, "questions")
  cat(sprintf("<assignment key: %d group%s, %d question%s, %s points>\n",
              length(unique(x$group)), if (length(unique(x$group)) == 1) "" else "s",
              length(qs), if (length(qs) == 1) "" else "s",
              fmt_pts(sum(vapply(qs, `[[`, 0, "points")))))
  print(tibble::as_tibble(unclass_key(x)), ...)
  invisible(x)
}

unclass_key <- function(x) {
  attr(x, "questions") <- NULL
  class(x) <- setdiff(class(x), "assignment_key")
  x
}

#' Blank answer sheet for students
#'
#' Writes the answer sheet that each group fills in: One row per question,
#' with an empty `answer` column. The sheet carries no answers, so it is safe
#' to post.
#'
#' @param questions a list of [assignment_question()] objects.
#' @param file optional CSV file to write.
#' @param group optional group name to fill in on the sheet.
#' @return A tibble with `group`, `id`, `type`, `points`, `prompt` and
#'   `answer`, invisibly when `file` is given.
#' @examples
#' qs <- list(assignment_question("alpha", function(d) 0, prompt = "Coefficient alpha"),
#'            assignment_question("map", type = "text", points = 3,
#'                                prompt = "Interpret the item-person map"))
#' assignment_sheet(qs, group = "group01")
#' @export
assignment_sheet <- function(questions, file = NULL, group = "") {
  questions <- as_questions(questions)
  out <- tibble::tibble(
    group = group, id = names(questions),
    type = vapply(questions, `[[`, "", "type"),
    points = vapply(questions, `[[`, 0, "points"),
    prompt = vapply(questions, `[[`, "", "prompt"),
    answer = ifelse(vapply(questions, `[[`, "", "type") == "text", "(write this one in your report)", ""))
  if (!is.null(file)) {
    utils::write.csv(as.data.frame(out), file, row.names = FALSE, na = "")
    return(invisible(out))
  }
  out
}

#' Mark answer sheets against each group's key
#'
#' Reads the groups' answer sheets, marks every number, choice and set
#' question against that group's key, adds the marks you gave the written
#' answers, and returns a gradebook.
#'
#' @param answers a folder of answer-sheet CSV files (from
#'   [assignment_sheet()]), a vector of such files, or a data frame with
#'   `group`, `id` and `answer` columns. When a sheet's `group` column is
#'   empty, the file name (without `.csv`) is used.
#' @param key an [assignment_key()] result.
#' @param written optional marks for the `"text"` questions: A data frame
#'   with `group`, `id` and `points` columns.
#' @param roster optional data frame with a `group` column and one row per
#'   student, such as a gradebook export from your learning management
#'   system. Each student then gets their group's total.
#' @param column the name of the score column in the gradebook.
#' @param file optional CSV file to write the gradebook to.
#' @return An `assignment_marks` object: A list with `marks` (one row per
#'   group and question: the answer, the key, `correct` and `points`),
#'   `totals` (one row per group: `auto`, `written`, `total` and `max`) and
#'   `gradebook` (`totals`, or the roster with the `column` score added).
#' @examples
#' qs <- list(assignment_question("alpha", function(d) ctt_reliability(d)$alpha, tol = 0.01),
#'            assignment_question("why", type = "text", points = 2))
#' sets <- assignment_data(nfc[, sprintf("nfc%02d", 1:16)], groups = 2, seed = 1)
#' key <- assignment_key(sets, qs)
#' answers <- data.frame(group = c("group01", "group02"), id = "alpha",
#'                       answer = c(key$key[key$group == "group01" & key$id == "alpha"], "0.5"))
#' written <- data.frame(group = c("group01", "group02"), id = "why", points = c(2, 1))
#' assignment_mark(answers, key, written = written)
#' @export
assignment_mark <- function(answers, key, written = NULL, roster = NULL,
                            column = "Assignment", file = NULL) {
  if (!inherits(key, "assignment_key")) stop("`key` must come from assignment_key().", call. = FALSE)
  qs <- attr(key, "questions")
  ans <- read_answers(answers)
  ans <- ans[ans$id %in% key$id, , drop = FALSE]
  ans <- ans[!duplicated(ans[c("group", "id")], fromLast = TRUE), , drop = FALSE]
  unknown <- setdiff(unique(ans$group), key$group)
  if (length(unknown))
    warning(sprintf("No key for group(s): %s. Their answers are ignored.", paste(unknown, collapse = ", ")),
            call. = FALSE)
  k <- as.data.frame(unclass_key(key), stringsAsFactors = FALSE)
  k <- k[k$group %in% unique(ans$group), , drop = FALSE]
  given <- ans$answer[match(paste(k$group, k$id), paste(ans$group, ans$id))]
  k$answer <- ifelse(is.na(given), "", given)
  marked <- t(vapply(seq_len(nrow(k)), function(i) {
    mark_one(k$answer[i], k$key[i], k$type[i], k$points[i], k$tol[i])
  }, numeric(2)))
  k$correct <- marked[, 1]
  k$points_earned <- marked[, 2]
  if (!is.null(written)) {
    written <- as.data.frame(written)
    if (!all(c("group", "id", "points") %in% names(written)))
      stop("`written` needs `group`, `id` and `points` columns.", call. = FALSE)
    txt <- which(k$type == "text")
    w <- written$points[match(paste(k$group[txt], k$id[txt]), paste(written$group, written$id))]
    over <- !is.na(w) & w > k$points[txt]
    if (any(over)) stop("A written mark is higher than the question's points.", call. = FALSE)
    k$points_earned[txt] <- ifelse(is.na(w), NA_real_, w)
  }
  marks <- tibble::tibble(group = k$group, id = k$id, type = k$type, answer = k$answer,
                          key = k$key, correct = as.logical(ifelse(k$type == "text", NA, k$correct)),
                          points = k$points_earned, max = k$points)
  groups <- unique(marks$group)
  tot <- function(g, auto) {
    m <- marks[marks$group == g & (marks$type != "text") == auto, ]
    if (!auto && anyNA(m$points)) return(NA_real_)
    sum(m$points)
  }
  totals <- tibble::tibble(group = groups,
                           auto = vapply(groups, tot, 0, auto = TRUE, USE.NAMES = FALSE),
                           written = vapply(groups, tot, 0, auto = FALSE, USE.NAMES = FALSE),
                           max = sum(vapply(qs, `[[`, 0, "points")))
  totals$total <- totals$auto + totals$written
  totals <- totals[c("group", "auto", "written", "total", "max")]
  gradebook <- totals
  if (!is.null(roster)) {
    roster <- as.data.frame(roster, stringsAsFactors = FALSE)
    if (!"group" %in% names(roster)) stop("`roster` needs a `group` column.", call. = FALSE)
    roster[[column]] <- totals$total[match(roster$group, totals$group)]
    gradebook <- tibble::as_tibble(roster)
  }
  if (!is.null(file)) utils::write.csv(as.data.frame(gradebook), file, row.names = FALSE, na = "")
  structure(list(marks = marks, totals = totals, gradebook = gradebook), class = "assignment_marks")
}

read_answers <- function(answers) {
  if (is.data.frame(answers)) {
    a <- as.data.frame(answers, stringsAsFactors = FALSE)
  } else {
    if (!is.character(answers)) stop("`answers` must be a folder, CSV files or a data frame.", call. = FALSE)
    files <- if (length(answers) == 1 && dir.exists(answers))
      list.files(answers, pattern = "\\.csv$", full.names = TRUE, ignore.case = TRUE) else answers
    if (!length(files)) stop("No answer sheets (.csv) found.", call. = FALSE)
    a <- do.call(rbind, lapply(files, function(f) {
      d <- utils::read.csv(f, colClasses = "character", check.names = FALSE, strip.white = TRUE)
      names(d) <- tolower(trimws(names(d)))
      if (!all(c("id", "answer") %in% names(d)))
        stop(sprintf("%s needs `id` and `answer` columns.", basename(f)), call. = FALSE)
      g <- if ("group" %in% names(d)) d$group else rep("", nrow(d))
      g[is.na(g) | !nzchar(trimws(g))] <- tools::file_path_sans_ext(basename(f))
      data.frame(group = trimws(g), id = trimws(d$id), answer = d$answer, stringsAsFactors = FALSE)
    }))
  }
  if (!all(c("group", "id", "answer") %in% names(a)))
    stop("`answers` needs `group`, `id` and `answer` columns.", call. = FALSE)
  a$group <- trimws(as.character(a$group))
  a$id <- trimws(as.character(a$id))
  a$answer <- trimws(as.character(a$answer))
  a$answer[is.na(a$answer)] <- ""
  a[c("group", "id", "answer")]
}

split_set <- function(s) {
  v <- trimws(unlist(strsplit(s, "[,;]")))
  unique(tolower(v[nzchar(v)]))
}

# Returns c(correct 0/1 or share, points earned).
mark_one <- function(answer, key, type, points, tol) {
  if (type == "text") return(c(NA_real_, NA_real_))
  if (type == "number") {
    a <- suppressWarnings(as.numeric(gsub("[[:space:]]", "", sub(",", ".", answer, fixed = TRUE))))
    ok <- !is.na(a) && abs(a - as.numeric(key)) <= tol + 1e-9
    return(c(ok, ok * points))
  }
  k <- split_set(key)
  if (type == "choice") {
    ok <- nzchar(answer) && tolower(trimws(answer)) %in% k
    return(c(ok, ok * points))
  }
  a <- split_set(answer)
  if (!length(k)) {
    ok <- !length(a) || all(a %in% c("none", "no items", "0"))
    return(c(ok, ok * points))
  }
  a <- setdiff(a, "none")
  share <- max(0, (sum(a %in% k) - sum(!a %in% k)) / length(k))
  c(share == 1, round(share * points, 2))
}

#' @export
print.assignment_marks <- function(x, ...) {
  t <- x$totals
  cat(sprintf("<assignment marks: %d group%s, out of %s>\n", nrow(t), if (nrow(t) == 1) "" else "s",
              fmt_pts(t$max[1])))
  pending <- sum(is.na(t$written))
  if (pending) cat(sprintf("Written answers still to mark for %d group%s.\n", pending,
                           if (pending == 1) "" else "s"))
  print(t, ...)
  invisible(x)
}
