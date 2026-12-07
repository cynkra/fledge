test_that("check_clean() works with allowed files", {
  tempdir <- withr::local_tempdir(pattern = "fledge-commit-version")
  repo <- create_repo(tempdir)
  withr::local_dir(repo$repo)
  file.create("blop.R")
  expect_snapshot(error = TRUE, {
    check_clean(allowed = "NEWS.md")
  })

  file.create("onemore.R")
  expect_snapshot(error = TRUE, {
    check_clean(allowed = "NEWS.md")
  })

  file.create("onemore.R")
  expect_snapshot(error = TRUE, {
    check_clean(allowed = c("blop.R", "NEWS.md"))
  })
})

test_that("check_clean() works with forbidden files", {
  tempdir <- withr::local_tempdir(pattern = "fledge-commit-version")
  repo <- create_repo(tempdir)
  withr::local_dir(repo$repo)
  file.create("blop.R")
  expect_silent(check_clean(forbidden = "DESCRIPTION"))
  expect_silent(check_clean(allowed = "blop.R", forbidden = "blop.R"))

  expect_snapshot(error = TRUE, {
    check_clean(forbidden = c("blop.R", "DESCRIPTION"))
  })

  file.create("onemore.R")
  expect_snapshot(error = TRUE, {
    check_clean(forbidden = c("blop.R", "onemore.R"))
  })
})
