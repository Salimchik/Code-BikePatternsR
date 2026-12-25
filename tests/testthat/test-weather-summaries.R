testthat::test_that("grouped weather statistics handle empty groups and single days", {
  small <- data.frame(
    weather = factor(
      c("Clear", "Clear", "Clear", "Light rain or snow"),
      levels = c("Clear", "Light rain or snow", "Heavy rain or snow")
    ),
    cnt = c(1, 2, 9, 7)
  )

  summary <- summarize_rentals_by_group(small, cnt, weather)

  testthat::expect_identical(as.character(summary$weather), levels(small$weather))
  testthat::expect_identical(summary$days, c(3L, 1L, 0L))
  testthat::expect_equal(summary$average, c(4, 7, NA_real_))
  testthat::expect_equal(summary$median, c(2, 7, NA_real_))
  testthat::expect_equal(summary$variance, c(19, NA_real_, NA_real_))
})
