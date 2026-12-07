test_that("bump_version() works -- dev", {
  local_demo_project(quiet = TRUE)

  tempdir_remote <- withr::local_tempdir(pattern = "remote")
  create_remote(tempdir_remote)

  usethis::use_r("bla")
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

  usethis::use_r("bla")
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

  usethis::use_r("bla")
  fast_git_add("R/bla.R")
  gert::git_commit("* Add cool bla.")

  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9000")

  expect_snapshot(bump_version(which = "major"))
  expect_equal(as.character(desc::desc_get_version()), "1.0.0")
  expect_snapshot_file("NEWS.md", "NEWS-nondev.md", compare = compare_file_text)
})

test_that("bump_version() works -- pre-minor", {
  local_demo_project(quiet = TRUE)

  tempdir_remote <- withr::local_tempdir(pattern = "remote")
  create_remote(tempdir_remote)

  usethis::use_r("bla")
  fast_git_add("R/bla.R")
  gert::git_commit("feat: Add cool bla.")

  local({
    local_fledge_quiet()
    bump_version()
  })
  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9001")

  usethis::use_r("blop")
  fast_git_add("R/blop.R")
  gert::git_commit("fix: Fix blop.")

  expect_snapshot(bump_version(which = "pre-minor"))

  # Version is bumped, committed, and tagged like a dev version
  expect_equal(as.character(desc::desc_get_version()), "0.0.99.9900")
  expect_equal(get_last_version_tag()[["name"]], "v0.0.99.9900")
  expect_equal(nrow(gert::git_status()), 0)

  # Sections of all preceding dev versions are merged into one
  expect_equal(
    grep("^# ", readLines("NEWS.md"), value = TRUE),
    "# tea 0.0.99.9900"
  )
  expect_snapshot_file("NEWS.md", "NEWS-pre-minor.md", compare = compare_file_text)
})

test_that("bump_version() works -- pre-major", {
  local_demo_project(quiet = TRUE)

  tempdir_remote <- withr::local_tempdir(pattern = "remote")
  create_remote(tempdir_remote)

  usethis::use_r("bla")
  fast_git_add("R/bla.R")
  gert::git_commit("feat: Add cool bla.")

  local({
    local_fledge_quiet()
    bump_version()
  })
  expect_equal(as.character(desc::desc_get_version()), "0.0.0.9001")

  usethis::use_r("blop")
  fast_git_add("R/blop.R")
  gert::git_commit("fix: Fix blop.")

  expect_snapshot(bump_version(which = "pre-major"))

  # Version is bumped, committed, and tagged like a dev version
  expect_equal(as.character(desc::desc_get_version()), "0.99.99.9900")
  expect_equal(get_last_version_tag()[["name"]], "v0.99.99.9900")
  expect_equal(nrow(gert::git_status()), 0)

  # Sections of all preceding dev versions are merged into one
  expect_equal(
    grep("^# ", readLines("NEWS.md"), value = TRUE),
    "# tea 0.99.99.9900"
  )
  expect_snapshot_file("NEWS.md", "NEWS-pre-major.md", compare = compare_file_text)
})

test_that("bump_version() errors informatively for forbidden notifications", {
  local_demo_project(quiet = TRUE)

  usethis::use_r("bla")
  fast_git_add("R/bla.R")
  gert::git_commit("* Add cool bla.")

  desc::desc_set_dep("bla")

  expect_snapshot(error = TRUE, bump_version())
})

test_that("bump_version() errors informatively for wrong branch", {
  local_demo_project(quiet = TRUE)

  usethis::use_r("bla")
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

test_that("get_main_branch() falls back to the configuration with a warning if the remote can't be queried", {
  repo <- withr::local_tempdir(pattern = "main-branch")
  gert::git_init(repo)
  gert::git_config_set("init.defaultbranch", "trunk", repo = repo)
  gert::git_remote_add(file.path(repo, "does-not-exist"), "origin", repo = repo)

  expect_error(get_main_branch_remote("origin", repo))
  # The message of the parent condition depends on the libgit2 version.
  cnd <- expect_warning(main_branch <- get_main_branch(repo), "can't be queried")
  expect_match(conditionMessage(cnd), "origin", fixed = TRUE)
  expect_match(conditionMessage(cnd), "trunk", fixed = TRUE)
  expect_s3_class(cnd$parent, "error")
  expect_equal(main_branch, "trunk")
})

test_that("get_main_branch() falls back silently if the remote reports no default branch", {
  repo <- withr::local_tempdir(pattern = "main-branch")
  remote <- withr::local_tempdir(pattern = "main-branch-remote")
  gert::git_init(repo)
  gert::git_config_set("init.defaultbranch", "trunk", repo = repo)
  gert::git_init(remote, bare = TRUE)
  gert::git_remote_add(remote, "origin", repo = repo)

  expect_no_warning(main_branch <- get_main_branch(repo))
  expect_equal(main_branch, "trunk")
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

test_that("get_main_branch() does not cache the fallback to the configuration", {
  repo <- withr::local_tempdir(pattern = "main-branch")
  remote <- file.path(withr::local_tempdir(pattern = "main-branch-remote"), "remote")
  gert::git_init(repo)
  gert::git_config_set("user.name", "Test", repo = repo)
  gert::git_config_set("user.email", "test@example.com", repo = repo)
  gert::git_config_set("init.defaultbranch", "trunk", repo = repo)
  writeLines("a", file.path(repo, "a"))
  gert::git_add("a", repo = repo)
  gert::git_commit("First commit", repo = repo)
  gert::git_branch_create("devel", repo = repo)
  gert::git_remote_add(remote, "origin", repo = repo)

  # The remote does not exist yet.
  expect_warning(main_branch <- get_main_branch(repo), "can't be queried")
  expect_equal(main_branch, "trunk")

  # The remote becomes reachable in the same session.
  gert::git_clone(repo, remote, bare = TRUE, verbose = FALSE)
  expect_no_warning(main_branch <- get_main_branch(repo))
  expect_equal(main_branch, "devel")

  # The result from the remote is cached.
  unlink(remote, recursive = TRUE)
  expect_no_warning(main_branch <- get_main_branch(repo))
  expect_equal(main_branch, "devel")
})

test_that("get_main_branch() fails if neither remote nor configuration give a branch", {
  local_mocked_bindings(get_main_branch_config = function(repo) character())
  repo <- withr::local_tempdir(pattern = "main-branch")
  remote <- withr::local_tempdir(pattern = "main-branch-remote")
  gert::git_init(repo)

  # No remote.
  expect_snapshot(error = TRUE, {
    get_main_branch(repo)
  })

  # A remote that can't be queried.
  # The message of the parent condition depends on the libgit2 version.
  gert::git_remote_add(file.path(repo, "does-not-exist"), "origin", repo = repo)
  cnd <- expect_error(get_main_branch(repo), "can't be queried")
  expect_s3_class(cnd$parent, "error")

  # A remote without a default branch.
  gert::git_init(remote, bare = TRUE)
  gert::git_remote_set_url(remote, "origin", repo = repo)
  expect_snapshot(error = TRUE, {
    get_main_branch(repo)
  })
})
