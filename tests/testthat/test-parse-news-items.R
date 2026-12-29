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
