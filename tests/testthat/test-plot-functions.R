testthat::test_that("all eight charts display the expected data from the full dataset", {
  # Render to a temporary graphics device without creating Rplots.pdf.
  withr::local_pdf(NULL)
  bike <- prepare_bike_data(read.csv(file.path(project_dir, "data/raw/day.csv")))
  plots <- list(
    plot_daily_rentals(bike, FALSE),
    plot_monthly_rentals_by_year(bike, FALSE),
    plot_days_by_season_weather(bike, FALSE),
    plot_rentals_by_weekday(bike, FALSE),
    plot_rentals_by_day_type(bike, FALSE),
    plot_rentals_by_weather(bike, "Fall", FALSE),
    plot_rentals_by_temperature(bike, FALSE),
    plot_top_rental_days(bike, FALSE)
  )

  # Building the plot checks the layers and scales as well as the object type.
  for (plot in plots) {
    testthat::expect_s3_class(plot, "ggplot")
    testthat::expect_no_error(ggplot2::ggplotGrob(plot))
  }
  testthat::expect_equal(plots[[1]]$data$cnt, bike$cnt)
  monthly <- plots[[2]]$data
  january <- subset(bike, yr == 0 & mnth == 1)
  testthat::expect_equal(monthly$average_rentals[
    monthly$year == "2011" & monthly$month == 1 & monthly$user_type == "Casual users"
  ], mean(january$casual))
  testthat::expect_identical(sum(plots[[3]]$data$days), 731L)
  monday <- subset(bike, weekday == 1)
  weekday <- subset(plots[[4]]$data, weekday == "Mon" & user_type == "Registered users")
  testthat::expect_equal(weekday$average_rentals, mean(monday$registered))
  testthat::expect_equal(plots[[5]]$data$casual, bike$casual)
  testthat::expect_equal(plots[[5]]$data$registered, bike$registered)
  testthat::expect_identical(nrow(plots[[6]]$data), 2L * sum(bike$season == "Fall"))
  testthat::expect_identical(nrow(plots[[7]]$data), 3L * nrow(bike))
  temperature <- subset(plots[[7]]$data, rental_metric == "Total rentals")
  testthat::expect_equal(temperature$temp, bike$temp)
  testthat::expect_equal(temperature$rentals, bike$cnt)

  top <- plots[[8]]$data
  expected <- bike[order(-bike$cnt, bike$dteday)[1:5], ]
  testthat::expect_identical(as.character(unique(top$day)), as.character(expected$dteday))
  testthat::expect_equal(as.numeric(tapply(top$rentals, top$day, sum)[as.character(expected$dteday)]), expected$cnt)
  testthat::expect_equal(expected$cnt[1], 8714)
  testthat::expect_identical(as.character(expected$dteday[1]), "2012-09-15")
})

testthat::test_that("all charts can render empty, single-day and filtered datasets", {
  withr::local_pdf(NULL)
  bike <- prepare_bike_data(read.csv(file.path(project_dir, "data/raw/day.csv")))
  summer <- subset(bike, yr == 1 & season == "Summer")
  single <- subset(summer, weathersit == 3)
  selections <- list(bike[FALSE, ], single, summer)

  for (selected in selections) {
    plots <- list(
      plot_daily_rentals(selected, FALSE),
      plot_monthly_rentals_by_year(selected, FALSE),
      plot_days_by_season_weather(selected, FALSE),
      plot_rentals_by_weekday(selected, FALSE),
      plot_rentals_by_day_type(selected, FALSE),
      plot_rentals_by_weather(selected, "Summer", FALSE),
      plot_rentals_by_temperature(selected, FALSE),
      plot_top_rental_days(selected, FALSE)
    )
    for (plot in plots) {
      testthat::expect_no_error(ggplot2::ggplotGrob(plot))
    }
  }

  empty_plot <- plot_daily_rentals(bike[FALSE, ], FALSE)
  testthat::expect_identical(empty_plot$labels$subtitle, "No days match the selected filters.")
  testthat::expect_identical(plot_monthly_rentals_by_year(bike[FALSE, ], FALSE)$labels$subtitle,
    "No days match the selected filters.")
  one_day <- plot_daily_rentals(single, FALSE)
  testthat::expect_s3_class(one_day$layers[[1]]$geom, "GeomPoint")
  testthat::expect_equal(ggplot2::layer_data(one_day)$y, 4459)

  weather_plot <- plot_rentals_by_weather(summer, "Summer", FALSE)
  rain <- subset(weather_plot$data, weather == "Light rain or snow")
  testthat::expect_identical(as.character(rain$user_type), c("Casual users", "Registered users"))
  testthat::expect_equal(rain$rentals, c(1264, 3195))
  testthat::expect_false(any(weather_plot$data$weather == "Heavy rain or snow"))
  testthat::expect_equal(nrow(ggplot2::layer_data(weather_plot)), 2 * nrow(summer))
  testthat::expect_error(plot_rentals_by_weather(bike, "Autumn", FALSE), "Choose one season")
  testthat::expect_error(plot_rentals_by_weather(bike, c("Winter", "Summer"), FALSE), "Choose one season")
})

testthat::test_that("monthly and weekday averages use available rental values", {
  bike <- prepare_bike_data(read.csv(file.path(project_dir, "data/raw/day.csv")))
  # Two Mondays in January: only one known casual value and neither registered value.
  small <- subset(bike, yr == 0 & mnth == 1 & weekday == 1)[1:2, ]
  small$casual <- c(NA_real_, 12)
  small$registered <- c(NA_real_, NA_real_)

  monthly_plot <- plot_monthly_rentals_by_year(small, FALSE)
  weekday_plot <- plot_rentals_by_weekday(small, FALSE)
  testthat::expect_match(monthly_plot$labels$caption, "Averages use known counts")
  testthat::expect_match(weekday_plot$labels$caption, "Averages use known rental counts")
  monthly <- subset(monthly_plot$data, year == "2011" & month == 1)
  weekday <- subset(weekday_plot$data, weekday == "Mon")
  for (summary in list(monthly, weekday)) {
    testthat::expect_equal(summary$average_rentals[summary$user_type == "Casual users"], 12)
    testthat::expect_true(is.na(summary$average_rentals[summary$user_type == "Registered users"]))
  }
})
