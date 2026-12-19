testthat::test_that("weather counts preserve all season and weather combinations", {
  small <- data.frame(
    season = c("Winter", "Winter", "Summer"),
    weather = c("Clear", "Clear", "Light rain or snow")
  )
  counts <- weather_day_counts(small)

  testthat::expect_identical(nrow(counts), 16L)
  testthat::expect_identical(anyDuplicated(counts[c("season", "weather")]), 0L)
  testthat::expect_identical(counts$days[counts$season == "Winter" & counts$weather == "Clear"], 2L)
  testthat::expect_identical(counts$days[counts$season == "Summer" & counts$weather == "Light rain or snow"], 1L)
  testthat::expect_identical(sum(counts$days == 0L), 14L)
})

testthat::test_that("weather counts match the known totals for the original dataset", {
  raw_days <- read.csv(file.path(project_dir, "data", "raw", "day.csv"))
  counts <- weather_day_counts(prepare_bike_data(raw_days))
  by_weather <- tapply(counts$days, counts$weather, sum)

  expected <- c(
    "Clear" = 463L, "Mist or cloudy" = 247L,
    "Light rain or snow" = 21L, "Heavy rain or snow" = 0L
  )
  testthat::expect_identical(sum(counts$days), 731L)
  testthat::expect_identical(as.integer(by_weather[names(expected)]), unname(expected))
})
