testthat::test_that("average rentals uses the known observations", {
  testthat::expect_equal(average_rentals(c(1, 2, 9)), 4)
  testthat::expect_equal(average_rentals(c(3, NA_real_, 9)), 6)
})

testthat::test_that("average rentals is unavailable without any known values", {
  testthat::expect_identical(average_rentals(numeric(0)), NA_real_)
  testthat::expect_identical(average_rentals(c(NA_real_, NA_real_)), NA_real_)
})

testthat::test_that("average rentals rejects text", {
  testthat::expect_error(average_rentals(c("1", "2")), "Rental counts must be numeric.")
})

testthat::test_that("rental summary calculates a sample variance and a median", {
  # For 1, 2 and 9, the squared deviations from 4 add up to 38.
  expected <- list(n = 3L, average = 4, median = 2, variance = 19)
  testthat::expect_equal(summarize_rentals(c(1, 2, 9)), expected)
})

testthat::test_that("rental summary agrees with decimal references within tolerance", {
  expected <- list(n = 3L, average = 0.2, median = 0.2, variance = 0.01)
  testthat::expect_equal(summarize_rentals(c(0.1, 0.2, 0.3)), expected, tolerance = 1e-10)
})

testthat::test_that("empty and all-missing groups have no rental statistics", {
  expected <- list(n = 0L, average = NA_real_, median = NA_real_, variance = NA_real_)
  testthat::expect_identical(summarize_rentals(numeric(0)), expected)
  testthat::expect_identical(summarize_rentals(c(NA_real_, NA_real_)), expected)
})

testthat::test_that("one known value gives an average and median with no variance", {
  expected <- list(n = 1L, average = 7, median = 7, variance = NA_real_)
  testthat::expect_identical(summarize_rentals(c(NA_real_, 7)), expected)
})

testthat::test_that("missing values do not count as known days in a rental summary", {
  expected <- list(n = 2L, average = 3, median = 3, variance = 8)
  testthat::expect_equal(summarize_rentals(c(1, NA_real_, 5)), expected)
})

testthat::test_that("zero rentals are counted as observations", {
  expected <- list(n = 2L, average = 0, median = 0, variance = 0)
  testthat::expect_equal(summarize_rentals(c(0, 0)), expected)
})

testthat::test_that("rental summary rejects text", {
  testthat::expect_error(summarize_rentals(c("1", "2")), "Rental counts must be numeric.")
})

testthat::test_that("reordering values leaves the rental statistics unchanged", {
  expected <- summarize_rentals(c(1, NA_real_, 2, 9))
  testthat::expect_equal(summarize_rentals(c(9, 2, 1, NA_real_)), expected)
})
