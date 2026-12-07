test_that("bump_version() works -- dev", {
  local_demo_project(quiet = TRUE)

  tempdir_remote <- withr::local_tempdir(pattern = "remote")
  create_remote(tempdir_remote)

  use_r("bla")
  fast_git_add("R/bla.R")
  gert::git_commit("* Add cool bla.")

  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9000")

  expect_snapshot({
    bump_version()
  })

  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9001")
  expect_equal(get_last_version_tag()[["name"]], "v0.0.0.9001")
  expect_snapshot_file("NEWS.md", compare = compare_file_text)

  cat("\n", file = "NEWS.md", append = TRUE)
  fast_git_add("NEWS.md")
  gert::git_commit("fledge: Edit NEWS.")

  ## no changes ----
  expect_snapshot(error = TRUE, {
    bump_version(no_change_behavior = "fail")
  })

  expect_snapshot(bump_version(no_change_behavior = "noop"))
  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9001")
  expect_equal(get_last_version_tag()[["name"]], "v0.0.0.9001")

  expect_snapshot(bump_version(no_change_behavior = "bump"))
  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9002")
  expect_equal(get_last_version_tag()[["name"]], "v0.0.0.9002")
  expect_snapshot_file("NEWS.md", "NEWS2.md", compare = compare_file_text)
})

test_that("bump_version() works -- dev squash", {
  local_demo_project(quiet = TRUE)

  # Important for the squash to actually create a different commit
  gert::git_config_set("merge.ff", "false")

  tempdir_remote <- withr::local_tempdir(pattern = "remote")
  create_remote(tempdir_remote)

  use_r("bla")
  fast_git_add("R/bla.R")
  gert::git_commit("* Add cool bla.")

  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9000")

  gert::git_branch_create("fledge")

  expect_snapshot({
    bump_version(check_default_branch = FALSE)
  })

  gert::git_branch_checkout("main")
  gert::git_merge("fledge", squash = TRUE)

  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9001")
  expect_equal(get_last_version_tag()[["name"]], "v0.0.0.9001")
  expect_snapshot_file("NEWS.md", "NEWS3.md", compare = compare_file_text)

  cat("\n", file = "NEWS.md", append = TRUE)
  fast_git_add("NEWS.md")
  gert::git_commit("fledge: Edit NEWS.")

  ## no changes ----
  expect_snapshot(error = TRUE, {
    bump_version(no_change_behavior = "fail")
  })

  expect_snapshot(bump_version(no_change_behavior = "noop"))
  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9001")
  expect_equal(get_last_version_tag()[["name"]], "v0.0.0.9001")

  expect_snapshot(bump_version(no_change_behavior = "bump"))
  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9002")
  expect_equal(get_last_version_tag()[["name"]], "v0.0.0.9002")
  expect_snapshot_file("NEWS.md", "NEWS4.md", compare = compare_file_text)
})

test_that("bump_version() works -- not dev", {
  local_demo_project(quiet = TRUE)

  tempdir_remote <- withr::local_tempdir(pattern = "remote")
  create_remote(tempdir_remote)

  use_r("bla")
  fast_git_add("R/bla.R")
  gert::git_commit("* Add cool bla.")

  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9000")

  expect_snapshot(bump_version(which = "major"))
  expect_equal(as.character(desc::desc_get_version()), "1.0.0")
  expect_snapshot_file("NEWS.md", "NEWS-nondev.md", compare = compare_file_text)
})

test_that("bump_version() errors informatively for forbidden notifications", {
  local_demo_project(quiet = TRUE)

  use_r("bla")
  fast_git_add("R/bla.R")
  gert::git_commit("* Add cool bla.")

  desc::desc_set_dep("bla")

  expect_snapshot(error = TRUE, bump_version())
})

test_that("bump_version() errors informatively for wrong branch", {
  local_demo_project(quiet = TRUE)

  use_r("bla")
  fast_git_add("R/bla.R")
  gert::git_commit("* Add cool bla.")

  gert::git_branch_create("bla", checkout = TRUE)

  expect_snapshot(error = TRUE, bump_version())
})


test_that("bump_version() errors well for wrong arguments", {
  expect_snapshot(error = TRUE, bump_version(no_change_behavior = "blabla"))

  expect_snapshot(error = TRUE, bump_version(which = "blabla"))
})

test_that("bump_version() does nothing if no preamble and not interactive", {
  local_demo_project(quiet = TRUE)

  news_lines <- readLines("NEWS.md")
  preamble_lines <- 1:2
  brio::write_lines(news_lines[-preamble_lines], "NEWS.md")

  expect_snapshot(bump_version())
})

test_that("get_main_branch() falls back to the configuration if the remote can't be queried", {
  repo <- withr::local_tempdir(pattern = "main-branch")
  gert::git_init(repo)
  gert::git_config_set("init.defaultbranch", "trunk", repo = repo)
  gert::git_remote_add(file.path(repo, "does-not-exist"), "origin", repo = repo)

  expect_equal(get_main_branch_remote("origin", repo), character())
  expect_equal(get_main_branch(repo), "trunk")
})

test_that("get_main_branch() prefers the remote over the configuration", {
  repo <- withr::local_tempdir(pattern = "main-branch")
  remote <- withr::local_tempdir(pattern = "main-branch-remote")
  gert::git_init(repo)
  gert::git_config_set("user.name", "Test", repo = repo)
  gert::git_config_set("user.email", "test@example.com", repo = repo)
  gert::git_config_set("init.defaultbranch", "trunk", repo = repo)
  writeLines("a", file.path(repo, "a"))
  gert::git_add("a", repo = repo)
  gert::git_commit("First commit", repo = repo)
  gert::git_branch_create("devel", repo = repo)
  gert::git_clone(repo, remote, bare = TRUE, verbose = FALSE)
  gert::git_remote_add(remote, "origin", repo = repo)
  gert::git_fetch("origin", repo = repo, verbose = FALSE)

  expect_equal(get_main_branch(repo), "devel")
})

test_that("get_main_branch() fails if neither remote nor configuration give a branch", {
  repo <- withr::local_tempdir(pattern = "main-branch")
  gert::git_init(repo)
  config <- gert::git_config(repo)
  skip_if(
    "init.defaultbranch" %in% config$name,
    "init.defaultBranch is set outside of the repository"
  )

  expect_equal(get_main_branch_config(repo), character())
  expect_snapshot(error = TRUE, {
    get_main_branch(repo)
  })

  gert::git_remote_add(file.path(repo, "does-not-exist"), "origin", repo = repo)
  expect_snapshot(error = TRUE, {
    get_main_branch(repo)
  })
})
