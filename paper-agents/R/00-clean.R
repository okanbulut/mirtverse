# Clean model and scaffold names in the SWE-bench Verified runs.
# One model = one model family and version; dates and snapshot suffixes are
# dropped, and the order of words in Anthropic names is made consistent.

norm_one_model <- function(x) {
  x <- tolower(trimws(x))
  x <- sub("^https?://huggingface\\.co/", "", x)
  x <- sub("^(openai|moonshot|mistralai|meta-llama|qwen|agentica-org)/", "", x)
  x <- gsub("[ _]", "-", x)
  x <- gsub("(\\d)\\.(\\d)", "\\1-\\2", x)             # 3.5 -> 3-5
  x <- sub("-(19|20)\\d{6}$", "", x)                    # -20241022
  x <- sub("-(19|20)\\d{2}-\\d{2}-\\d{2}$", "", x)      # -2024-08-06
  x <- sub("-(0[1-9]|1[0-2])\\d{2}$", "", x)            # -2512, -0905 (yymm/mmdd style)
  x <- sub("-preview$", "", x)
  x <- sub("^amazon\\.", "", x); x <- sub("-v1:0$", "", x)
  # claude-4-sonnet -> claude-sonnet-4; claude-4-5-opus -> claude-opus-4-5
  m <- regmatches(x, regexec("^claude-([0-9](?:-[0-9])?)-(opus|sonnet|haiku)$", x, perl = TRUE))[[1]]
  if (length(m)) x <- paste0("claude-", m[3], "-", m[2])
  x <- sub("^claude-4-1-opus$", "claude-opus-4-1", x)
  x <- sub("^gpt-5-0807-global$", "gpt-5", x)
  x
}

norm_model <- function(x) {
  if (is.na(x) || tolower(x) %in% c("undisclosed", "unknown", "")) return(NA_character_)
  parts <- unique(vapply(strsplit(x, " \\+ ")[[1]], norm_one_model, ""))
  paste(sort(parts), collapse = " + ")
}

norm_scaffold <- function(x) {
  x <- tolower(trimws(x))
  x <- gsub("[ _]", "-", x)
  x <- sub("-?v?\\d+(\\.\\d+)*$", "", x)   # version suffixes
  x <- sub("^composio-swe-?kit$", "composio-swekit", x)
  x
}

clean_runs <- function(d) {
  am <- unique(d$model)
  map_m <- setNames(vapply(am, norm_model, ""), am)
  as_ <- unique(d$scaffold)
  map_s <- setNames(vapply(as_, norm_scaffold, ""), as_)
  d$model_raw <- d$model; d$scaffold_raw <- d$scaffold
  d$model <- unname(map_m[d$model]); d$scaffold <- unname(map_s[d$scaffold])
  # an undisclosed model is its own level, so it adds nothing to the model effect
  und <- is.na(d$model)
  d$model[und] <- paste0("undisclosed:", d$agent[und])
  d$ensemble <- grepl(" \\+ ", d$model)
  d
}
