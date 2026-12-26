testthat::test_that("the full project exports valid data, tables and figures", {
  # Copy the real scripts into a temporary project and run each in a fresh R session.
  test_project <- withr::local_tempdir()
  withr::local_dir(test_project)
  dir.create("R")
  dir.create("data/raw", recursive = TRUE)
  scripts <- c("01_load_and_inspect.R", "02_clean_data.R", "03_basic_analysis.R", "04_visualize.R")
  helpers <- c("functions.R", "plot_functions.R", "bike_analysis.R", "bike_charts.R")
  stopifnot(all(file.copy(file.path(project_dir, "R", c(scripts, helpers)), "R")))
  stopifnot(file.copy(file.path(project_dir, "data/raw/day.csv"), "data/raw"))
  input_hash <- tools::md5sum("data/raw/day.csv")
  rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  run_script <- function(script) {
    output <- system2(rscript, c("--vanilla", shQuote(file.path("R", script))),
      stdout = TRUE, stderr = TRUE)
    testthat::expect_null(attr(output, "status"), info = paste(output, collapse = "\n"))
    output
  }
  inspection <- run_script(scripts[1])
  testthat::expect_equal(sum(grepl("PASS.*Check passed", inspection)), 4)
  run_script(scripts[2])
  run_script(scripts[3])
  run_script(scripts[4])
  testthat::expect_identical(tools::md5sum("data/raw/day.csv"), input_hash)

  raw_days <- read.csv("data/raw/day.csv")
  clean <- read.csv("data/processed/bike_clean.csv")
  testthat::expect_identical(dim(clean), c(731L, 18L))
  testthat::expect_identical(clean$dteday, as.character(seq(as.Date("2011-01-01"), as.Date("2012-12-31"), by = "day")))
  testthat::expect_false(anyNA(clean))
  testthat::expect_identical(anyDuplicated(clean$instant), 0L)
  testthat::expect_identical(clean$cnt, raw_days$cnt[order(raw_days$dteday)])
  testthat::expect_identical(clean$casual + clean$registered, clean$cnt)

  table_sizes <- c(day_type_summary = 2L, weather_group_summary = 2L,
    season_summary = 4L, weather_summary = 4L, user_type_summary = 3L,
    season_day_type_comparison = 4L, top5_days = 5L, season_weather_user_summary = 32L)
  table_files <- file.path("output/tables", paste0(names(table_sizes), ".csv"))
  testthat::expect_setequal(list.files("output/tables", pattern = "[.]csv$"), basename(table_files))
  tables <- lapply(table_files, read.csv)
  names(tables) <- names(table_sizes)
  testthat::expect_identical(vapply(tables, nrow, integer(1)), table_sizes)
  testthat::expect_true(all(vapply(tables, function(data) !"X" %in% names(data), logical(1))))

  # Verify the original non-weather comparisons directly against daily values.
  testthat::expect_equal(tables$day_type_summary$average,
    c(mean(raw_days$cnt[raw_days$workingday == 1]), mean(raw_days$cnt[raw_days$workingday == 0])))
  testthat::expect_equal(tables$season_summary$average,
    as.numeric(tapply(raw_days$cnt, raw_days$season, mean)))
  testthat::expect_equal(tables$user_type_summary$average,
    unname(colMeans(raw_days[c("casual", "registered", "cnt")])))
  by_day_type <- tapply(raw_days$cnt, list(raw_days$season, raw_days$workingday), mean)
  testthat::expect_equal(unname(as.matrix(tables$season_day_type_comparison[-1])), unname(by_day_type))
  top <- tables$top5_days
  testthat::expect_identical(top$cnt, head(sort(raw_days$cnt, decreasing = TRUE), 5))
  testthat::expect_identical(top$dteday[1], "2012-09-15")
  testthat::expect_identical(top$casual + top$registered, top$cnt)

  expected_figures <- c("01_daily_rentals_over_time.png", "02_monthly_rentals_by_year.png",
    "03_days_by_season_weather.png", "04_average_rentals_by_weekday.png",
    "05_rentals_by_day_type.png", paste0("06_rentals_by_weather_", c("winter", "spring", "summer", "fall"), ".png"),
    "07_rentals_by_temperature.png", "08_top5_rental_days.png")
  testthat::expect_setequal(list.files("output/figures", pattern = "[.]png$"), expected_figures)
  for (filename in expected_figures) {
    image <- png::readPNG(file.path("output/figures", filename), native = TRUE)
    testthat::expect_true(all(dim(image) >= 1000L), info = filename)
  }

  # Generating the numeric outputs again must produce the same contents.
  numeric_files <- c("data/processed/bike_clean.csv", table_files)
  original <- lapply(numeric_files, read.csv)
  run_script(scripts[2])
  run_script(scripts[3])
  testthat::expect_identical(lapply(numeric_files, read.csv), original)
  testthat::expect_identical(tools::md5sum("data/raw/day.csv"), input_hash)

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

  # Independently recompute the new joint statistics from the daily source records.
  reference <- function(values) {
    if (length(values) == 0L) return(c(0, NA_real_, NA_real_, NA_real_))
    c(length(values), mean(values), stats::median(values), stats::var(values))
  }
  for (i in seq_len(nrow(weather))) {
    testthat::expect_equal(unname(unlist(weather[i, stat_columns])),
      reference(raw_days$cnt[raw_days$weathersit == i]))
  }
  for (i in seq_len(nrow(joint))) {
    row <- joint[i, ]
    season_code <- match(row$season, c("Winter", "Spring", "Summer", "Fall"))
    weather_code <- match(row$weather, c("Clear", "Mist or cloudy", "Light rain or snow", "Heavy rain or snow"))
    column <- c("Casual users" = "casual", "Registered users" = "registered")[[row$user_type]]
    values <- raw_days[[column]][raw_days$season == season_code & raw_days$weathersit == weather_code]
    testthat::expect_equal(unname(unlist(row[stat_columns])), reference(values))
  }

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
