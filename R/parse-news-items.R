# General --------------------

collect_news <- function(commits, no_change_message = NULL) {
  newsworthy_items <- get_newsworthy_items(commits)

  if (is.null(newsworthy_items)) {
    if (is.null(no_change_message)) {
      if (nrow(commits) <= 1) {
        no_change_message <- same_as_previous()
      } else {
        no_change_message <- internal_changes_only()
      }
    }

    if (!is.na(no_change_message)) {
      newsworthy_items <- parse_bullet_commit(sprintf("- %s", no_change_message))
      if (fledge_chatty()) cli_alert_info(no_change_message)
    }
  } else {
    if (fledge_chatty()) {
      no <- nrow(newsworthy_items)
      entry_word <- if (no == 1) "entry" else "entries"
      cli_alert_success("Found {.val {no}} NEWS-worthy {entry_word}.")
    }
  }

  newsworthy_items
}

get_newsworthy_items <- function(commits) {
  if (fledge_chatty()) {
    cli_alert("Digesting messages from {.field {nrow(commits)}} commits.")
  }

  split(commits, seq_len(nrow(commits))) %>%
    purrr::map(treat_commit_message) %>%
    purrr::keep(~ !is.null(.)) %>%
    bind_rows()
}

treat_commit_message <- function(commit_df) {
  default_newsworthy <- commit_df$message %>%
    gsub("\r\n", "\n", .) %>%
    purrr::discard(~ . == "") %>%
    purrr::map_chr(remove_housekeeping) %>%
    purrr::map(extract_newsworthy_items)

  # For empty commit messages
  if (length(default_newsworthy) == 0) {
    return(NULL)
  }

  if (nrow(default_newsworthy[[1]]) > 0) {
    return(default_newsworthy[[1]])
  }

  if (commit_df$merge && !is_fledge_message(commit_df$message)) {
    tibble::tibble(
      description = commit_df$message,
      type = default_type(),
      breaking = FALSE,
      scope = NA
    )
  } else {
    NULL
  }
}


remove_housekeeping <- function(message) {
  strsplit(message, "\n---", fixed = TRUE)[[1]][1]
}

is_fledge_message <- function(message) {
  grepl("^fledge: ", message)
}

extract_newsworthy_items <- function(message) {
  # Skip our commits
  if (is_fledge_message(message)) {
    return(tibble::tibble())
  }

  # Calls parse_conventional_commit() or parse_bullet_commit()
  parse_merge_commit(message)
}

# Bullet commits ------

parse_bullet_commit <- function(message) {
  message_lines <- strsplit(message, "\n", fixed = TRUE)[[1]]
  bullets <- purrr::keep(message_lines, is_bullet_message)
  bullets <- trimws(sub(bullet_pattern(), "", bullets))

  meta <- parse_squash_info(message)
  if (!is.null(meta["pr"])) {
    bullets <- trimws(sub(sprintf("\\(%s\\)", meta["pr"]), "", bullets))
  }

  if (!is.null(meta)) {
    description <- sprintf("%s (%s).", bullets, toString(meta))
  } else {
    description <- bullets
  }

  tibble::tibble(
    description = description,
    type = default_type(),
    breaking = FALSE,
    scope = NA
  )
}

bullet_pattern <- function() {
  "^[*-]"
}

is_bullet_message <- function(message) {
  grepl(bullet_pattern(), message)
}

# Conventional commits -----
conventional_commit_types <- function() {
  c(
    "Bug fixes" = "fix",
    "Features" = "feat",
    "Build system, external dependencies" = "build",
    "Chore" = "chore",
    "Continuous integration" = "ci",
    "Documentation" = "doc",
    "Documentation" = "docs",
    "Code style" = "style",
    "Refactoring" = "refactor",
    "Performance" = "perf",
    "Testing" = "test"
  )
}

default_type <- function() {
  "Uncategorized"
}

translate_type <- function(type) {
  standard <- names(conventional_commit_types())[conventional_commit_types() == tolower(type)]

  if (length(standard) > 0) {
    standard
  } else {
    type
  }
}

conventional_commit_header_pattern <- function() {
  # Type is a noun
  # There can be a scope
  # Compulsory space after the colon
  "^[A-Za-z]*(\\(.*\\))?!?:[[:space:]]"
}

is_conventional_commit <- function(message) {
  grepl(conventional_commit_header_pattern(), message)
}

# Detects a `BREAKING CHANGE:` or `BREAKING-CHANGE:` footer,
# read more generously than Conventional Commits 1.0.0 defines it.
#
# What counts: the token starts a line and is followed by a colon,
# then by spaces or tabs and text, or by text on an indented next line.
# The lines between it and the closest blank line above, if any,
# must be other footers (`Token: text` or `Token #text`,
# with letters, digits, `_` and `-` in the token) and their indented continuation lines.
# So any paragraph of the body that starts with the token counts,
# not only the last block of the message:
# a quoted commit message or release note, or a code block after a blank line, also do.
#
# What does not count: a token in other case, a token on the first two lines,
# and a token after a line that is not a footer.
# That includes a footer without a space after the colon (`Refs:1`),
# and one with characters outside ASCII in its token.
# A lone carriage return does not end a line.
#
# Each line is looked at a fixed number of times,
# so the time is linear in the length of the message.
# Expects one message, and returns one value.
has_breaking_change_footer <- function(message) {
  message <- gsub("\r\n", "\n", message, fixed = TRUE)
  lines <- unlist(strsplit(message, "\n", fixed = TRUE))
  n <- length(lines)

  blank <- !grepl("[^ \t]", lines)
  indented <- grepl("^[ \t]", lines) & !blank
  after_blank <- c(TRUE, blank[-n])[seq_len(n)]
  footer <- grepl("^[A-Za-z0-9_-]+(: | #)", lines)
  token <- grepl("^BREAKING[ -]CHANGE:[ \t]+[^ \t]", lines) |
    (grepl("^BREAKING[ -]CHANGE:[ \t]*$", lines) & c(indented[-1], FALSE)[seq_len(n)])

  # A line that ends the run of footers its paragraph starts with
  breaks_run <- !blank & !footer & (!indented | after_blank)
  n_breaks <- cumsum(breaks_run)
  last_blank <- cummax(ifelse(blank, seq_len(n), 0L))
  n_breaks_before <- n_breaks - breaks_run - c(0L, n_breaks)[last_blank + 1L]

  # The blank line must not be the first line of the message.
  # After leading blank lines, the token may start the first paragraph.
  any(token & last_blank > 1L & n_breaks_before == 0L)
}

parse_conventional_commit <- function(
  message,
  breaking_footer = has_breaking_change_footer(message)
) {
  type_matches <- regexpr(conventional_commit_header_pattern(), message)
  header <- regmatches(message, type_matches)

  type <- sub("(\\(.*\\))?!?:[[:space:]]$", "", header)
  type <- translate_type(type)

  scope <- regmatches(header, regexpr("(\\(.*\\))", header))
  scope <- if (length(scope) > 0) {
    gsub("[\\(\\)]", "", scope)
  } else {
    NA
  }

  description <- sub(header, "", message, fixed = TRUE)

  description <- add_squash_info(description)

  # A breaking change is marked with `!` in the header
  # or with a `BREAKING CHANGE:` or `BREAKING-CHANGE:` footer in the body.
  breaking <- grepl("!:", header) || breaking_footer
  breaking_prefix <- if (breaking) {
    "Breaking change: "
  } else {
    ""
  }
  tibble::tibble(
    description = trimws(sprintf("%s%s", breaking_prefix, description)),
    type = type,
    breaking = breaking,
    scope = scope
  )
}

# Squash commits ------

author_pattern <- function() {
  "^Co-authored-by:"
}

parse_squash_info <- function(description) {
  description_lines <- strsplit(description, "\n")[[1]]
  author_lines <- description_lines[grepl(author_pattern(), description_lines)]
  authors <- rematch2::re_match(author_lines, "<.*@users.noreply.github.com>")$.match
  authors <- stats::na.omit(authors)

  if (length(author_lines) == 0 || length(authors) == 0) {
    return(NULL)
  }

  authors <- sub("^<", "", authors)
  authors <- sub("@.*", "", authors)

  meta <- sprintf("@%s", authors)

  # If there are co-authors, this is a merge commit so use its syntax
  pr <- rematch2::re_match(description_lines[1], "(#[0-9]*)")$.match
  if (!is.na(pr)) {
    meta <- c(meta, "pr" = pr)
  }

  meta
}

add_squash_info <- function(description) {
  description_lines <- strsplit(description, "\n")[[1]]

  meta <- parse_squash_info(description)
  if (!is.null(meta["pr"])) {
    description_lines[1] <- trimws(sub(sprintf("\\(%s\\)", meta["pr"]), "", description_lines[1]))
  }

  description <- trimws(paste(description_lines[!grepl(author_pattern(), description_lines)], collapse = "\n"))

  if (!is.null(meta)) {
    sprintf("%s (%s)", description, toString(meta))
  } else {
    description
  }
}

# Merge commits -----

parse_merge_commit <- function(message) {
  pr_data <- harvest_pr_data(message)
  pr_number <- pr_data$pr_number

  if (is.na(pr_number)) {
    title <- pr_data$title
    description <- message
  } else {
    pr_numbers <- toString(c(unlist(pr_data$issue_numbers), if (!is.na(pr_number)) paste0("#", pr_number)))

    title <- if (is.na(pr_data$title)) {
      sprintf("- PLACEHOLDER https://github.com/%s/pull/%s", github_slug(), pr_number)
    } else {
      pr_data$title
    }
    ctb <- if (is.na(pr_data$external_ctb)) {
      ""
    } else {
      sprintf("@%s, ", pr_data$external_ctb)
    }

    description <- sprintf("%s (%s%s).", title, ctb, pr_numbers)
  }

  if (is_conventional_commit(title)) {
    # The description of a pull request is built from its title only,
    # so the footer is looked up in the original message.
    return(parse_conventional_commit(
      description,
      breaking_footer = has_breaking_change_footer(message)
    ))
  } else {
    return(parse_bullet_commit(description))
  }
}


is_merge_commit <- function(message) {
  grepl("(^Merge pull request #([0-9]+) from)|( [(]#[0-9]+[)]\n)", message)
}

harvest_pr_data <- function(message) {
  pr_number <- regmatches(message, regexpr("(?<=#)[0-9]+", message, perl = TRUE))

  if (length(pr_number) == 0) {
    return(tibble::tibble(
      title = strsplit(message, "\n")[[1]][[1]],
      pr_number = NA_integer_,
      issue_numbers = list(numeric()),
      external_ctb = NA_character_,
    ))
  }

  check_gh_pat(NULL)

  slug <- github_slug()
  org <- sub("/.*", "", slug)
  repo <- sub(".*/", "", slug)

  failure_message <- sprintf("Could not get title for PR #%s", pr_number)

  if (!has_internet()) {
    cli::cli_alert_warning("{failure_message} (no internet connection)")
    pr_info <- NULL
    issue_info <- NULL
  } else {
    pr_info <- tryCatch(
      {
        # suppressMessages() for quiet mocking
        suppressMessages(
          gh(glue("GET /repos/{slug}/pulls/{pr_number}"))
        )
      },
      error = function(e) {
        print(e)
        cli::cli_alert_warning(failure_message)
        return(NULL)
      }
    )
    issue_info <- tryCatch(
      {
        # suppressMessages() for quiet mocking
        suppressMessages(gh::gh_gql(
          sprintf(
            '{
  repository(owner: "%s", name: "%s") {
    pullRequest(number: %s) {
      id
      closingIssuesReferences(first: 50) {
        edges {
          node {
            number
            repository {
              nameWithOwner
            }
          }
        }
      }
    }
  }
}',
            org, repo, pr_number
          )
        ))
      },
      error = function(e) {
        print(e)
        cli::cli_alert_warning("Could not get linked issues for PR #{.val {pr_number}}")
        return(NULL)
      }
    )
  }

  pr_sender <- pr_info$head$repo$owner$login

  external_ctb <- NA_character_
  if (!is.null(pr_sender)) {
    repo_owner <- sub("/.*", "", github_slug(get_remote_name()))
    if (pr_sender != repo_owner) {
      external_ctb <- pr_sender
    }
  }

  format_linked_issue <- function(x, slug) {
    issue_repo <- x$node$repository$nameWithOwner
    repo <- if (issue_repo == slug) {
      ""
    } else {
      issue_repo
    }

    paste0(repo, "#", x$node$number)
  }
  issue_numbers <- purrr::map_chr(
    issue_info$data$repository$pullRequest$closingIssuesReferences$edges,
    format_linked_issue, github_slug(get_remote_name())
  )

  tibble::tibble(
    # FIXME: Better default message without PR info
    # if the message is already in Conventional Commit format
    title = pr_info$title %||% paste0("- ", message),
    pr_number = pr_number,
    issue_numbers = list(issue_numbers),
    external_ctb = external_ctb,
  )
}

has_internet <- function() {
  # impossible as fledge imports httr2 that imports curl :-)
  if (!rlang::is_installed("curl")) {
    return(FALSE)
  }
  if (nzchar(Sys.getenv("FLEDGE_YES_INTERNET_TEST"))) {
    return(TRUE)
  }
  if (nzchar(Sys.getenv("FLEDGE_NO_INTERNET_TEST"))) {
    return(FALSE)
  }
  curl::has_internet()
}

same_as_previous <- function() {
  "Same as previous version."
}

internal_changes_only <- function() {
  "Internal changes only."
}

added_changelog <- function() {
  # same as in usethis
  "Added a `NEWS.md` file to track changes to the package."
}
