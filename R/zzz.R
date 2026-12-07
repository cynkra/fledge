.onLoad <- function(libname, pkgname) {
  # Only the result from the remote is cached, see get_main_branch().
  get_main_branch_remote <<- memoise::memoise(get_main_branch_remote)
}
