sample_days <- data.frame(
  instant = c(4L, 2L, 1L, 3L),
  dteday = c("2012-06-25", "2011-03-22", "2011-01-01", "2011-10-01"),
  season = c(3L, 2L, 1L, 4L),
  workingday = c(1L, 1L, 0L, 0L),
  weathersit = c(1L, 3L, 2L, 4L),
  casual = c(2L, 1L, 3L, 4L),
  registered = c(8L, 19L, 17L, 6L),
  cnt = c(10L, 20L, 20L, 10L)
)

testthat::test_that("preparation sorts and labels days without changing the source", {
  original <- sample_days
  prepared <- prepare_bike_data(sample_days)

  testthat::expect_identical(sample_days, original)
  testthat::expect_identical(prepared$instant, 1:4)
  testthat::expect_identical(prepared$dteday, as.Date(c(
    "2011-01-01", "2011-03-22", "2011-10-01", "2012-06-25"
  )))
  testthat::expect_identical(as.character(prepared$season), c("Winter", "Spring", "Fall", "Summer"))
  testthat::expect_identical(as.character(prepared$day_type), c(
    "Weekend or holiday", "Working day", "Weekend or holiday", "Working day"
  ))
  testthat::expect_identical(as.character(prepared$weather), c(
    "Mist or cloudy", "Light rain or snow", "Heavy rain or snow", "Clear"
  ))
  testthat::expect_identical(prepared$workingday, c(0L, 1L, 0L, 1L))
  testthat::expect_identical(prepared$weathersit, c(2L, 3L, 4L, 1L))
  testthat::expect_identical(prepared$casual, c(3L, 1L, 4L, 2L))
  testthat::expect_identical(prepared$registered, c(17L, 19L, 6L, 8L))
  testthat::expect_identical(prepared$cnt, c(20L, 20L, 10L, 10L))
})

testthat::test_that("preparation leaves duplicate records available for review", {
  repeated <- sample_days[c(3L, 3L), ]
  prepared <- prepare_bike_data(repeated)

  testthat::expect_identical(prepared$instant, c(1L, 1L))
  testthat::expect_identical(prepared$dteday, as.Date(rep("2011-01-01", 2L)))
})
