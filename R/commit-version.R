commit_version_impl <- function() {
  check_only_staged(c("DESCRIPTION", news_path()))

  if (is_last_commit_bump()) {
    if (fledge_chatty()) {
      cli_alert("Resetting to previous commit.")
    }
    gert::git_reset_soft(gert::git_log(max = 2)[2, "commit"])
    amending <- TRUE
  } else {
    amending <- FALSE
  }

  gert::git_add(c("DESCRIPTION", news_path()))

  if (nrow(gert::git_status(staged = TRUE)) > 0) {
    if (fledge_chatty()) {
      cli_alert("Committing changes.")
    }

    # For stable examples output (R Markdown etc.)
    # Default to DESCRIPTION fields
    if (in_example()) {
      author <- default_gert_author()
      committer <- default_gert_committer()
    } else {
      author <- NULL
      committer <- NULL
    }

    gert::git_commit(get_commit_message(), author = author, committer = committer)
  }

  amending
}

is_last_commit_bump <- function() {
  gert::git_log(max = 1)$message == get_commit_message()
}

get_commit_message <- function(version) {
  desc <- desc::desc(file = "DESCRIPTION")
  version <- desc$get_version()

  # gert always appends a newline to the commit messages
  paste0("fledge: Bump version to ", version, "\n")
}

# Checks the state of the working tree, as reported by `gert::git_status()`.
# With `forbidden = NULL`, no file other than those in `allowed` may be changed.
# Otherwise, only the files in `forbidden` are checked, and all others may be changed.
# The arguments must be named, because the two modes are easy to confuse.
check_clean <- function(..., allowed = character(), forbidden = NULL) {
  check_dots_empty()

  status <- gert::git_status()

  if (is.null(forbidden)) {
    problematic_files <- setdiff(status$file, allowed)
    nfiles <- length(problematic_files)
    if (nfiles > 0) {
      cli_abort(c(
        x = "Found untracked/unstaged/staged {qty(nfiles)} file{?s} in the git index: {.file {problematic_files}}.",
        i = "Please commit or discard {qty(nfiles)} {?it/them} and try again."
      ))
    }
    return(invisible())
  }

  unexpected <- setdiff(forbidden[forbidden %in% status$file], allowed)
  if (length(unexpected) > 0) {
    unexpected_string <- toString(sprintf("`%s`", unexpected))
    cli_abort(c(
      x = "Unindexed change(s) in {unexpected_string}.",
      i = "Commit the change(s) before running any fledge function again."
    ))
  }
  invisible()
}

check_only_staged <- function(allowed_modifications) {
  staged <- gert::git_status(staged = TRUE)
  stopifnot(all(staged$status == "modified"))

  modified <- staged$file
  stopifnot(all(modified %in% allowed_modifications))
}

in_example <- function() {
  if (Sys.getenv("IN_PKGDOWN") != "") {
    return(TRUE)
  }

  is_test_repo <- (!is.na(desc::desc_get("context")))
  is_test_repo && !rlang::is_interactive()
}

desc_author_name <- function() {
  sub(" <.*", "", desc::desc_get_maintainer())
}

desc_author_email <- function() {
  sub(">", "", sub(".*<", "", desc::desc_get_maintainer()))
}

default_datetime <- function() {
  "2021-09-27 12:47:37Z"
}

default_gert_author <- function() {
  gert::git_signature(
    name = Sys.getenv("GIT_AUTHOR_NAME", desc_author_name()),
    email = Sys.getenv("GIT_AUTHOR_EMAIL", desc_author_email()),
    time = parsedate::parse_iso_8601(
      Sys.getenv("GIT_AUTHOR_DATE", default_datetime())
    )
  )
}

default_gert_committer <- function() {
  gert::git_signature(
    name = Sys.getenv("GIT_COMMITTER_NAME", desc_author_name()),
    email = Sys.getenv("GIT_COMMITTER_EMAIL", desc_author_email()),
    time = parsedate::parse_iso_8601(
      Sys.getenv("GIT_COMMITTER_DATE", default_datetime())
    )
  )
}
