testthat::test_that("permuting daily records preserves preparation and grouped statistics", {
  raw <- read.csv(file.path(project_dir, "data/raw/day.csv"))
  expected <- prepare_bike_data(raw)
  expected_summary <- summarize_rentals_by_group(expected, cnt, season, weather)

  # Repeat the property with three reproducible random permutations.
  withr::local_seed(42)
  for (i in seq_len(3L)) {
    order <- sample.int(nrow(raw))
    shuffled <- raw[order, ]
    prepared <- prepare_bike_data(shuffled)
    rownames(prepared) <- NULL
    testthat::expect_identical(prepared, expected)
    testthat::expect_equal(
      summarize_rentals_by_group(expected[order, ], cnt, season, weather),
      expected_summary
    )
  }
})

testthat::test_that("daily rentals and group counts are conserved after filtering", {
  bike <- prepare_bike_data(read.csv(file.path(project_dir, "data/raw/day.csv")))
  selections <- list(
    bike,
    subset(bike, yr == 0),
    subset(bike, yr == 1),
    subset(bike, yr == 1 & season == "Summer"),
    bike[FALSE, ]
  )

  for (selected in selections) {
    testthat::expect_true(all(selected$casual + selected$registered == selected$cnt))
    testthat::expect_identical(sum(weather_day_counts(selected)$days), nrow(selected))

    long <- daily_rentals_by_user(selected)
    testthat::expect_identical(nrow(long), 2L * nrow(selected))
    testthat::expect_equal(sum(long$rentals), sum(selected$cnt))
    joint <- summarize_rentals_by_group(long, rentals, season, weather, user_type)
    testthat::expect_true(all(tapply(joint$days, joint$user_type, sum) == nrow(selected)))
    testthat::expect_true(all(is.na(joint[joint$days == 0L, c("average", "median", "variance")])))
  }
})

testthat::test_that("summer 2012 summaries match the selected daily observations", {
  bike <- prepare_bike_data(read.csv(file.path(project_dir, "data/raw/day.csv")))
  summer <- subset(bike, yr == 1 & season == "Summer")
  summary <- summarize_rentals_by_group(summer, cnt, weather)
  testthat::expect_identical(summary$days, c(70L, 23L, 1L, 0L))

  # Calculate reference values directly from the selected rows using base R.
  for (i in seq_len(3L)) {
    counts <- summer$cnt[summer$weathersit == i]
    testthat::expect_equal(summary$average[i], mean(counts))
    testthat::expect_equal(summary$median[i], stats::median(counts))
    testthat::expect_equal(summary$variance[i], stats::var(counts))
  }
  testthat::expect_equal(summary$average[3], 4459)
  testthat::expect_true(is.na(summary$variance[3]))
  testthat::expect_true(all(is.na(summary[4, c("average", "median", "variance")])))
})
