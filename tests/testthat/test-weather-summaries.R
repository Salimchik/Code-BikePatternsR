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

testthat::test_that("weather CSV exports match daily data and the weather charts", {
  # Run the real analysis in a temporary project so test runs leave user outputs alone.
  test_project <- withr::local_tempdir()
  withr::local_dir(test_project)
  dir.create("R")
  dir.create("data/raw", recursive = TRUE)
  scripts <- c("03_basic_analysis.R", "functions.R", "plot_functions.R")
  stopifnot(all(file.copy(file.path(project_dir, "R", scripts), "R")))
  stopifnot(file.copy(file.path(project_dir, "data/raw/day.csv"), "data/raw"))
  invisible(capture.output(sys.source("R/03_basic_analysis.R", envir = new.env())))

  raw_days <- read.csv("data/raw/day.csv")
  weather <- read.csv("output/tables/weather_summary.csv")
  pooled <- read.csv("output/tables/weather_group_summary.csv")
  joint <- read.csv("output/tables/season_weather_user_summary.csv")
  stat_columns <- c("days", "average", "median", "variance")

  testthat::expect_identical(names(weather), c("weather", stat_columns))
  testthat::expect_identical(names(pooled), c("weather_group", stat_columns))
  testthat::expect_identical(weather$days, c(463L, 247L, 21L, 0L))
  testthat::expect_identical(pooled$days, c(463L, 268L))
  testthat::expect_equal(weather$median, c(4844, 4040, 1817, NA_real_))
  testthat::expect_true(all(is.na(weather[4, c("average", "median", "variance")])))

  # Check the combined group from its rows, with base R as the reference.
  other <- raw_days$cnt[raw_days$weathersit != 1]
  testthat::expect_equal(
    unname(unlist(pooled[2, stat_columns])),
    c(length(other), mean(other), stats::median(other), stats::var(other))
  )

  testthat::expect_identical(names(joint), c("season", "weather", "user_type", stat_columns))
  testthat::expect_identical(nrow(joint), 32L)
  testthat::expect_identical(anyDuplicated(joint[c("season", "weather", "user_type")]), 0L)
  testthat::expect_identical(sum(joint$days), 2L * nrow(raw_days))
  testthat::expect_identical(sum(joint$days == 0L), 8L)

  prepared <- prepare_bike_data(raw_days)
  chart3 <- plot_days_by_season_weather(prepared, use_bbc = FALSE)
  chart3_counts <- merge(
    joint, chart3$data, by = c("season", "weather"), suffixes = c(".table", ".chart")
  )
  testthat::expect_identical(nrow(chart3_counts), nrow(joint))
  testthat::expect_identical(chart3_counts$days.table, chart3_counts$days.chart)

  chart6 <- plot_rentals_by_weather(prepared, "Fall", use_bbc = FALSE)
  light_rain <- joint[joint$season == "Fall" & joint$weather == "Light rain or snow", ]
  testthat::expect_identical(light_rain$user_type, c("Casual users", "Registered users"))
  for (i in seq_len(nrow(light_rain))) {
    points <- chart6$data$rentals[
      chart6$data$weather == "Light rain or snow" &
        chart6$data$user_type == light_rain$user_type[i]
    ]
    testthat::expect_length(points, 10L)
    testthat::expect_equal(
      unname(unlist(light_rain[i, stat_columns])),
      c(length(points), mean(points), stats::median(points), stats::var(points))
    )
  }
})
