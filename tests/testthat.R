if (require(testthat)) {
  library(fledge0)
  test_check("fledge0")
} else {
  message("testthat not available.")
}
