test_that("Can parse conventional commits", {
  local_fledge_quiet()
  withr::local_envvar("FLEDGE_DATE" = "2023-01-23")
  withr::local_options(usethis.quiet = TRUE)

  repo <- withr::local_tempdir()
  withr::local_dir(repo)

  create_cc_repo()
  messages <- get_top_level_commits_impl(since = NULL)[["message"]]

  usethis::with_project(
    repo,
    usethis::use_description(fields = list(Package = "fledge")),
    force = TRUE
  )

  update_news(messages, which = "patch")

  expect_snapshot_file("NEWS.md")
})

test_that("Can parse breaking change footers", {
  expect_snapshot_tibble(
    extract_newsworthy_items("feat: add a\n\nBREAKING CHANGE: everything changed")
  )
  expect_snapshot_tibble(
    extract_newsworthy_items("fix(api): add b\n\nMore details.\n\nBREAKING-CHANGE: everything changed")
  )

  # Same result as before for commits without such a footer
  expect_false(extract_newsworthy_items("feat: add a\n\nNot a BREAKING CHANGE: nothing changed")$breaking)
  expect_false(extract_newsworthy_items("feat: BREAKING CHANGE: add a")$breaking)
  expect_false(extract_newsworthy_items("feat: add a\n\nbreaking change: nothing changed")$breaking)
  expect_identical(
    extract_newsworthy_items("feat!: add a\n\nBREAKING CHANGE: everything changed")$description,
    extract_newsworthy_items("feat: add a\n\nBREAKING CHANGE: everything changed")$description
  )
})

test_that("Breaking change footers must be footers", {
  # Wrapped prose that happens to start a line with the token
  expect_false(
    extract_newsworthy_items(
      "feat: add a\n\nThis is not a\nBREAKING CHANGE: nothing changed"
    )$breaking
  )
  # No blank line before the footer
  expect_false(
    extract_newsworthy_items(
      "feat: add a\nBREAKING CHANGE: everything changed"
    )$breaking
  )
  # No space after the colon
  expect_false(
    extract_newsworthy_items(
      "feat: add a\n\nBREAKING CHANGE:everything changed"
    )$breaking
  )
  # No text after the colon
  expect_false(
    extract_newsworthy_items(
      "feat: add a\n\nBREAKING CHANGE: \n\nMore details."
    )$breaking
  )

  # Another footer before the token in the same block
  expect_true(
    extract_newsworthy_items(
      "feat: add a\n\nReviewed-by: Z\nBREAKING CHANGE: everything changed"
    )$breaking
  )

  # The hyphenated token has the shape of any other footer:
  # it is still found before a trailing newline or another footer
  expect_true(
    extract_newsworthy_items(
      "feat: add a\n\nBREAKING-CHANGE: everything changed\n"
    )$breaking
  )
  expect_true(
    extract_newsworthy_items(
      "feat: add a\n\nReviewed-by: Z\nBREAKING-CHANGE: everything changed\nSigned-off-by: Y\n"
    )$breaking
  )
  expect_false(
    extract_newsworthy_items(
      "feat: add a\n\nBREAKING-CHANGE: \nSigned-off-by: Y\n"
    )$breaking
  )

  # Indented continuation lines after a footer are matched in linear time
  indented <- paste0(
    "feat: add a\n\nRefs: one\n",
    strrep("        continued\n", 30)
  )
  expect_no_warning(
    expect_false(extract_newsworthy_items(indented)$breaking)
  )
  expect_true(
    extract_newsworthy_items(
      paste0(indented, "BREAKING CHANGE: everything changed")
    )$breaking
  )

  # Windows line endings
  expect_true(
    extract_newsworthy_items(
      "feat: add a\r\n\r\nBREAKING CHANGE: everything changed"
    )$breaking
  )
  expect_false(
    extract_newsworthy_items(
      "feat: add a\r\nBREAKING CHANGE: everything changed"
    )$breaking
  )
})

test_that("Breaking change footers are found in a footer block", {
  # Digits and underscores in the token of a preceding footer
  expect_true(
    has_breaking_change_footer("feat: add a\n\nRefs2: 1\nBREAKING CHANGE: b")
  )
  expect_true(
    has_breaking_change_footer("feat: add a\n\nChange_Id: 1\nBREAKING CHANGE: b")
  )
  # More than one space, or a tab, after the colon
  expect_true(has_breaking_change_footer("feat: add a\n\nBREAKING CHANGE:  b"))
  expect_true(has_breaking_change_footer("feat: add a\n\nBREAKING CHANGE:\tb"))
  # The text on an indented next line
  expect_true(has_breaking_change_footer("feat: add a\n\nBREAKING CHANGE:\n  b"))
  expect_false(has_breaking_change_footer("feat: add a\n\nBREAKING CHANGE:\nb"))
  expect_false(
    has_breaking_change_footer("feat: add a\n\nBREAKING CHANGE:\n \n  b")
  )

  # The `Token #text` form of a preceding footer
  expect_true(
    has_breaking_change_footer("feat: add a\n\nRefs #1\nBREAKING CHANGE: b")
  )
  # An indented line cannot start the block
  expect_false(
    has_breaking_change_footer("feat: add a\n\n  indented\nBREAKING CHANGE: b")
  )

  # Documented limits: these lines are not footers, so they end the block
  expect_false(
    has_breaking_change_footer("feat: add a\n\nRefs:1\nBREAKING CHANGE: b")
  )
  expect_false(
    has_breaking_change_footer("feat: add a\n\nRef\u00e9: 1\nBREAKING CHANGE: b")
  )
  # A lone carriage return does not end a line
  expect_false(has_breaking_change_footer("feat: add a\r\rBREAKING CHANGE: b"))

  # Always one value
  expect_false(has_breaking_change_footer(""))
  expect_false(has_breaking_change_footer(character()))
})

test_that("Any paragraph that starts with the breaking change token counts", {
  # Not only the last block of the message
  not_last <- extract_newsworthy_items(
    "feat: add a\n\nBREAKING CHANGE: everything changed\n\nMore details."
  )
  expect_true(not_last$breaking)

  # A deliberate choice: quoted text after a blank line counts too
  expect_true(
    extract_newsworthy_items(
      "feat: add a\n\n```\n\nBREAKING CHANGE: quoted\n```\n\nMore details."
    )$breaking
  )

  # The token on the first line, or right after a leading blank line
  expect_false(has_breaking_change_footer("BREAKING CHANGE: everything changed"))
  expect_false(has_breaking_change_footer("\nBREAKING CHANGE: everything changed"))
})

test_that("`!` and a breaking change footer give one breaking entry", {
  both <- extract_newsworthy_items(
    "feat!: add a\n\nBREAKING CHANGE: everything changed"
  )
  expect_identical(nrow(both), 1L)
  expect_true(both$breaking)
  expect_identical(lengths(gregexpr("Breaking change: ", both$description)), 1L)
  expect_true(startsWith(both$description, "Breaking change: add a"))
})

test_that("Breaking change footers are looked up in linear time", {
  # Whitespace-only lines are both paragraph separators and indented lines
  k <- 32000
  shapes <- list(
    paste0("feat: add a\n", strrep(" \nRefs: 1\n", k)),
    paste0("feat: add a\n", strrep("\t\nCo-authored-by: A <a@b.c>\n", k)),
    paste0("feat: add a\n\nRefs: 1\n", strrep("  continued\n", k)),
    paste0("feat: add a\n\nBREAKING CHANGE:", strrep(" ", 10 * k))
  )
  for (shape in shapes) {
    elapsed <- system.time(found <- has_breaking_change_footer(shape))[["elapsed"]]
    expect_false(found)
    expect_lt(elapsed, 5)

    with_footer <- paste0(shape, "\n\nBREAKING CHANGE: everything changed")
    elapsed <- system.time(found <- has_breaking_change_footer(with_footer))[["elapsed"]]
    expect_true(found)
    expect_lt(elapsed, 5)
  }
})

test_that("Can parse breaking change footers in PR squash commits", {
  local_mocked_bindings(
    harvest_pr_data = function(message) {
      tibble::tibble(
        title = "feat: add a",
        pr_number = "12",
        issue_numbers = list(character()),
        external_ctb = NA_character_
      )
    }
  )

  with_footer <- extract_newsworthy_items(
    "feat: add a (#12)\n\nBREAKING CHANGE: everything changed"
  )
  expect_true(with_footer$breaking)
  expect_identical(with_footer$description, "Breaking change: add a (#12).")

  # Same result as before for squash commits without such a footer
  without_footer <- extract_newsworthy_items(
    "feat: add a (#12)\n\nMore details."
  )
  expect_false(without_footer$breaking)
  expect_identical(without_footer$description, "add a (#12).")
})

test_that("Breaking change footers are listed under breaking changes", {
  local_fledge_quiet()
  local_demo_project(quiet = TRUE)
  commits_df <- tibble::tibble(
    message = c(
      "feat: add a\n\nBREAKING CHANGE: everything changed",
      "feat: add b\n\nReviewed-by: Z"
    ),
    merge = c(FALSE, FALSE)
  )

  local_mocked_bindings(
    default_commit_range = function() commits_df
  )

  update_news(which = "minor")

  expect_snapshot_file("NEWS.md", "NEWS-breaking-footer.md")
})

test_that("Will use commits", {
  local_fledge_quiet()
  local_demo_project(quiet = TRUE)
  commits_df <- tibble::tibble(
    message = c("one", "two"),
    merge = c(TRUE, FALSE)
  )

  local_mocked_bindings(
    default_commit_range = function() commits_df
  )

  update_news(which = "minor")

  expect_snapshot_file("NEWS.md", "NEWS-merge.md")
})

test_that("Can parse Co-authored-by", {
  expect_snapshot(
    extract_newsworthy_items(
      "- blop\n-blip\n\nCo-authored-by: Person (<person@users.noreply.github.com>)"
    )
  )

  expect_snapshot(
    extract_newsworthy_items(
      "- blop\n\nCo-authored-by: Person (<person@users.noreply.github.com>)\nCo-authored-by: Someone Else (<else@users.noreply.github.com>)"
    )
  )

  expect_snapshot(
    extract_newsworthy_items(
      "feat: blop\n\nCo-authored-by: Person (<person@users.noreply.github.com>)"
    )
  )
})

test_that("Can parse PR merge commits", {
  withr::local_envvar("FLEDGE_TEST_GITHUB_SLUG" = "cynkra/fledge")

  with_mock_dir("pr", {
    withr::local_envvar("FLEDGE_YES_INTERNET_TEST" = "yes")
    withr::local_envvar("FLEDGE_TEST_SCOPES" = "bla")
    withr::local_envvar("GITHUB_PAT" = "ghp_111111111111111111111111111111111111111")
    expect_snapshot_tibble(
      extract_newsworthy_items(
        "Merge pull request #332 from cynkra/conventional-parsing"
      )
    )
  })
})

test_that("Can parse PR merge commits - external contributor", {
  withr::local_envvar("FLEDGE_TEST_GITHUB_SLUG" = "cynkra/fledge")

  with_mock_dir("pr0", {
    withr::local_envvar("FLEDGE_YES_INTERNET_TEST" = "yes")
    withr::local_envvar("FLEDGE_TEST_SCOPES" = "bla")
    withr::local_envvar("GITHUB_PAT" = "ghp_111111111111111111111111111111111111111")
    expect_snapshot(suppressMessages(
      # https://github.com/nealrichardson/httptest/issues/75
      extract_newsworthy_items("Merge pull request #18 from someone/conventional-parsing")
    ))
  })
})

test_that("Can parse PR merge commits - linked issues", {
  withr::local_envvar("FLEDGE_TEST_GITHUB_SLUG" = "cynkra/fledge")

  with_mock_dir("pr2", {
    withr::local_envvar("FLEDGE_YES_INTERNET_TEST" = "yes")
    withr::local_envvar("FLEDGE_TEST_SCOPES" = "bla")
    withr::local_envvar("GITHUB_PAT" = "ghp_111111111111111111111111111111111111111")
    expect_snapshot_tibble(
      extract_newsworthy_items("Merge pull request #328 from cynkra/blop")
    )
  })
})


test_that("Can parse PR merge commits - internet error", {
  withr::local_envvar("FLEDGE_TEST_SCOPES" = "bla")
  withr::local_envvar("GITHUB_PAT" = "ghp_111111111111111111111111111111111111111")
  withr::local_envvar("FLEDGE_TEST_GITHUB_SLUG" = "cynkra/fledge")
  withr::local_envvar("FLEDGE_NO_INTERNET_TEST" = "no")

  expect_snapshot(
    extract_newsworthy_items("Merge pull request #332 from cynkra/conventional-parsing")
  )
})

test_that("Can parse PR merge commits - PAT absence", {
  skip_if_offline()
  withr::local_envvar("FLEDGE_TEST_SCOPES" = "bla")
  withr::local_envvar("GITHUB_PAT" = "ghp_111111111111111111111111111111111111111")
  withr::local_envvar("FLEDGE_TEST_NO_PAT" = "blop")
  expect_snapshot(error = TRUE, {
    extract_newsworthy_items("Merge pull request #332 from cynkra/conventional-parsing")
  })
})

test_that("Can parse PR merge commits - other error", {
  withr::local_envvar("GITHUB_PAT" = "ghp_111111111111111111111111111111111111111")
  withr::local_envvar("FLEDGE_TEST_GITHUB_SLUG" = "cynkra/fledge")
  withr::local_envvar("FLEDGE_TEST_SCOPES" = "bla")

  local_mocked_bindings(gh = function(...) stop("bla"))

  with_mock_dir("pr", {
    expect_snapshot_tibble(
      harvest_pr_data("Merge pull request #332 from cynkra/conventional-parsing")
    )
  })
})

test_that("Can parse PR squash commits - linked issues", {
  withr::local_envvar("FLEDGE_TEST_GITHUB_SLUG" = "cynkra/fledge")

  with_mock_dir("pr2", {
    withr::local_envvar("FLEDGE_YES_INTERNET_TEST" = "yes")
    withr::local_envvar("FLEDGE_TEST_SCOPES" = "bla")
    withr::local_envvar("GITHUB_PAT" = "ghp_111111111111111111111111111111111111111")
    expect_snapshot_tibble(
      extract_newsworthy_items("feat: blop (#328)\n")
    )
  })
})

test_that("Both doc and docs prefixes are mapped to Documentation", {
  expect_equal(extract_newsworthy_items("doc: explain a")$type, "Documentation")
  expect_equal(extract_newsworthy_items("docs: explain a")$type, "Documentation")
})
