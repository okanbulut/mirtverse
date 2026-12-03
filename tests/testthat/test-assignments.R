items <- nfc[, sprintf("nfc%02d", 1:16)]
qs <- list(
  assignment_question("alpha", function(d) ctt_reliability(d)$alpha, tol = 0.01, points = 2),
  assignment_question("hardest", function(d) {
    it <- ctt_items(d)$table
    it$item[which.min(it$difficulty)]
  }, type = "choice"),
  assignment_question("low", function(d) {
    it <- ctt_items(d)$table
    it$item[order(it$rir)][1:2]
  }, type = "set", points = 2),
  assignment_question("map", type = "text", points = 3))

test_that("assignment_question() checks its input", {
  expect_error(assignment_question("", function(d) 1), "non-empty")
  expect_error(assignment_question("a", 1), "function")
  expect_error(assignment_question("a", function(d) 1, points = -1), "non-negative")
  expect_s3_class(assignment_question("w", type = "text"), "assignment_question")
  expect_output(print(qs[[1]]), "tolerance 0.01")
  expect_error(assignment_key(list(g = items), list(qs[[1]], qs[[1]])), "unique")
})

test_that("assignment_data() is reproducible and differs between groups", {
  a <- assignment_data(items, groups = 3, size = 0.5, seed = 9)
  b <- assignment_data(items, groups = 3, size = 0.5, seed = 9)
  expect_named(a, c("group01", "group02", "group03"))
  expect_identical(a, b)
  expect_equal(nrow(a$group01), round(0.5 * nrow(items)))
  expect_false(identical(a$group01, a$group02))
  expect_equal(nrow(assignment_data(items, c("red", "blue"), size = 100)$blue), 100)
  expect_error(assignment_data(items, 2, size = nrow(items) + 1), "between 2")
  d <- tempfile()
  assignment_data(items, 2, size = 50, dir = d)
  expect_setequal(list.files(d), c("group01.csv", "group02.csv"))
})

test_that("assignment_data() leaves the global random state alone", {
  set.seed(1)
  x <- runif(1)
  set.seed(1)
  assignment_data(items, 2)
  expect_equal(runif(1), x)
})

sets <- assignment_data(items, groups = 2, size = 0.6, seed = 3)
key <- assignment_key(sets, qs)

test_that("assignment_key() answers each question for each group", {
  expect_s3_class(key, "assignment_key")
  expect_equal(nrow(key), 8)
  a1 <- as.numeric(key$key[key$group == "group01" & key$id == "alpha"])
  expect_equal(a1, ctt_reliability(sets$group01)$alpha, tolerance = 1e-8)
  expect_true(is.na(key$key[key$id == "map"][1]))
  expect_match(key$key[key$id == "low"][1], "; ")
  expect_output(print(key), "2 groups, 4 questions, 8 points")
  bad <- list(assignment_question("x", function(d) stop("boom")))
  expect_error(assignment_key(sets, bad), "x failed for group01")
})

test_that("assignment_sheet() has no answers in it", {
  s <- assignment_sheet(qs, group = "group01")
  expect_equal(s$id, c("alpha", "hardest", "low", "map"))
  expect_true(all(s$answer[s$type != "text"] == ""))
  f <- tempfile(fileext = ".csv")
  assignment_sheet(qs, file = f)
  expect_true(file.exists(f))
})

test_that("assignment_mark() marks numbers, choices, sets and written answers", {
  k <- function(g, id) key$key[key$group == g & key$id == id]
  low1 <- strsplit(k("group01", "low"), "; ")[[1]]
  ans <- data.frame(
    group = rep(c("group01", "group02"), each = 3),
    id = rep(c("alpha", "hardest", "low"), 2),
    answer = c(format(round(as.numeric(k("group01", "alpha")), 2)), toupper(k("group01", "hardest")),
               paste(rev(low1), collapse = ", "),
               "0.10", "nfc99", paste(low1[1], "nfc99", sep = "; ")))
  written <- data.frame(group = "group01", id = "map", points = 2)
  m <- assignment_mark(ans, key, written = written)
  expect_s3_class(m, "assignment_marks")
  t1 <- m$totals[m$totals$group == "group01", ]
  expect_equal(t1$auto, 5)
  expect_equal(t1$written, 2)
  expect_equal(t1$total, 7)
  expect_equal(t1$max, 8)
  t2 <- m$totals[m$totals$group == "group02", ]
  expect_true(is.na(t2$written))
  expect_equal(t2$auto, 0)
  expect_output(print(m), "still to mark for 1 group")
  expect_error(assignment_mark(ans, key, written = data.frame(group = "group01", id = "map", points = 9)),
               "higher")
})

test_that("assignment_mark() reads a folder of sheets and fills a roster", {
  d <- tempfile()
  dir.create(d)
  s <- assignment_sheet(qs)
  s$answer[s$id == "alpha"] <- key$key[key$group == "group02" & key$id == "alpha"]
  utils::write.csv(s, file.path(d, "group02.csv"), row.names = FALSE)
  roster <- data.frame(Student = c("A", "B", "C"), group = c("group02", "group02", "group09"))
  f <- tempfile(fileext = ".csv")
  w <- data.frame(group = "group02", id = "map", points = 3)
  m <- assignment_mark(d, key, written = w, roster = roster, column = "A1", file = f)
  expect_equal(m$gradebook$A1, c(5, 5, NA))
  expect_true(is.na(assignment_mark(d, key, roster = roster)$gradebook$Assignment[1]))
  expect_true(file.exists(f))
  expect_warning(assignment_mark(data.frame(group = "zzz", id = "alpha", answer = "1"), key), "zzz")
})

test_that("mark_one() handles edge cases", {
  expect_equal(mark_one("0,87", "0.871", "number", 1, 0.01), c(1, 1))
  expect_equal(mark_one("", "0.871", "number", 1, 0.01), c(0, 0))
  expect_equal(mark_one("none", "", "set", 2, NA), c(1, 2))
  expect_equal(mark_one("a, b, c", "a; b", "set", 2, NA), c(0, 1))
  expect_equal(mark_one("rasch", "2PL; 3PL", "choice", 1, NA), c(0, 0))
})
