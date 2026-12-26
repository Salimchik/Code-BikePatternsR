testthat::test_that("weather panels share the filters and keep the comparison season local", {
  shiny::testServer(dashboard$bike_server(app_days), {
    session$setInputs(
      year = "all", season = bike_plot_seasons, weather = bike_weather_levels,
      day_type = "all", comparison_season = "Summer", reset = 0,
      summary_name = "season_weather_user_summary"
    )
    testthat::expect_identical(tables$weather_summary()$days, c(463L, 247L, 21L, 0L))
    testthat::expect_identical(tables$weather_group_summary()$days, c(463L, 268L))
    testthat::expect_equal(sum(weather_counts()$days), 731)
    joint <- selected_table()
    testthat::expect_equal(nrow(joint), 32)
    testthat::expect_equal(sum(joint$days == 0), 8)
    testthat::expect_equal(nrow(weather_plot()$data), 2 * 188)
    session$setInputs(comparison_season = "Winter")
    testthat::expect_equal(nrow(weather_plot()$data), 2 * 181)
    testthat::expect_identical(selected_table(), joint)

    session$setInputs(year = "2012", season = "Summer")
    testthat::expect_identical(selected_comparison_season(), "Summer")
    testthat::expect_identical(kpi_summary()$days, 94L)
    testthat::expect_identical(tables$weather_summary()$days, c(70L, 23L, 1L, 0L))
    testthat::expect_identical(tables$weather_group_summary()$days, c(70L, 24L))
    testthat::expect_match(output$sample_note, "70 clear")
    testthat::expect_equal(nrow(weather_plot()$data), 188)
    rain <- subset(selected_table(), season == "Summer" & weather == "Light rain or snow")
    testthat::expect_equal(rain$days, c(1, 1))
    testthat::expect_equal(rain$average, c(1264, 3195))
    testthat::expect_identical(rain$median, rain$average)
    testthat::expect_true(all(is.na(rain$variance)))
    zero <- subset(selected_table(), days == 0)
    testthat::expect_true(all(is.na(zero[c("average", "median", "variance")])))

    session$setInputs(weather = "Light rain or snow")
    testthat::expect_equal(as.character(filtered_data()$dteday), "2012-07-21")
    testthat::expect_equal(kpi_summary()$total, 4459)
    testthat::expect_equal(kpi_summary()$median, 4459)
    testthat::expect_equal(tables$top5_days()$cnt, 4459)
    # Simulate the single July dot. The x axis has text categories, but ggplot
    # offsets the dots horizontally. A click must use the offset coordinates.
    point <- list(
      x = 3.17, y = 1264, coords_img = list(x = 277, y = 273.6),
      img_css_ratio = list(x = 1, y = 1), panelvar1 = "Casual users",
      mapping = list(panelvar1 = "user_type"),
      domain = list(left = 0.4, right = 4.6, bottom = 0, top = 4000,
                    discrete_limits = list(x = bike_weather_levels)),
      range = list(left = 0, right = 420, bottom = 400, top = 0)
    )
    session$setInputs(by_weather_click = point)
    testthat::expect_match(output$by_weather_detail, "2012-07-21.*Casual users.*1,264")
    session$setInputs(weather = "Heavy rain or snow")
    testthat::expect_identical(selected_comparison_season(), "")
    testthat::expect_equal(output$days, "0")
    testthat::expect_equal(output$total, "0")
    testthat::expect_equal(output$average, "No data")
    testthat::expect_equal(output$share, "No data")
    testthat::expect_true(all(tables$user_type_summary()$days == 0))
    testthat::expect_true(all(is.na(tables$user_type_summary()$average)))
    testthat::expect_error(output$by_weather, "No days match")
    session$setInputs(reset = 1)
    testthat::expect_identical(kpi_summary()$days, 731L)
    testthat::expect_identical(selected_comparison_season(), "Summer")
    testthat::expect_identical(selected_table(), joint)
    testthat::expect_match(output$by_weather_detail, "Select a point")
  })
})

testthat::test_that("selections, panels and downloads follow the same filters", {
  shiny::testServer(dashboard$bike_server(app_days), {
    session$setInputs(
      year = "all", season = bike_plot_seasons, weather = bike_weather_levels,
      day_type = "all", reset = 0, summary_name = "top5_days"
    )
    testthat::expect_identical(names(tables), unname(dashboard$summary_choices))
    testthat::expect_equal(output$share, "81.17%")
    testthat::expect_match(output$monthly_note, "2011 and 2012")
    testthat::expect_identical(selected_table()$cnt[1], 8714L)
    testthat::expect_equal(as.character(selected_table()$dteday[1]), "2012-09-15")

    # At full scale a pointer can be a fraction of a day left of the peak.
    peak <- as.numeric(as.Date("2012-09-15"))
    session$setInputs(daily_click = list(
      x = peak - 0.6, y = 8714, coords_css = list(x = 99.4, y = 12.86),
      coords_img = list(x = 99.4, y = 12.86), img_css_ratio = list(x = 1, y = 1),
      domain = list(left = peak - 100, right = peak + 100, bottom = 0, top = 10000),
      range = list(left = 0, right = 200, bottom = 100, top = 0)
    ), top_click = list(y = 5))
    testthat::expect_match(output$daily_detail, "2012-09-15.*8,714")
    testthat::expect_match(output$top_detail, "2012-09-15.*8,714")
    session$setInputs(next_day = 1)
    testthat::expect_match(output$daily_detail, "2012-09-16")
    session$setInputs(previous_day = 1)
    testthat::expect_match(output$daily_detail, "2012-09-15")

    session$setInputs(year = "2012", season = "Summer")
    testthat::expect_null(selected_date())
    testthat::expect_match(output$daily_detail, "Select a day")
    testthat::expect_match(output$top_detail, "Select a bar")
    testthat::expect_match(output$monthly_note, "in 2012$")
    testthat::expect_equal(nrow(temperature_plot()$data), 3 * 94)
    testthat::expect_equal(sum(weekday_plot()$data$days), 2 * 94)
    testthat::expect_equal(sum(monthly_plot()$data$days, na.rm = TRUE), 2 * 94)

    # Use the actual download handler. Read the resulting CSV back into R.
    for (name in names(tables)) {
      session$setInputs(summary_name = name)
      testthat::expect_identical(selected_table(), tables[[name]]())
      csv <- read.csv(output$download, check.names = FALSE)
      testthat::expect_equal(csv, plain_table(selected_table()), tolerance = 1e-10, info = name)
    }

    session$setInputs(weather = character(0))
    testthat::expect_equal(output$days, "0")
    testthat::expect_error(output$daily, "No days match")
    testthat::expect_error(output$top, "No days match")
    testthat::expect_error(output$summary_table, "No days match")
    testthat::expect_equal(nrow(read.csv(output$download)), 0)
    session$setInputs(reset = 1)
    testthat::expect_equal(output$days, "731")
    testthat::expect_identical(output$total, "3,292,679")
    testthat::expect_identical(output$average, "4,504.35")
    testthat::expect_identical(output$share, "81.17%")
  })
})

testthat::test_that("a cached plot returns only for the same selection", {
  # Exercise the webR branch in a native test session as well.
  shiny::testServer(dashboard$bike_server(app_days, cache_plots = TRUE), {
    session$setInputs(
      year = "2011", season = bike_plot_seasons, weather = bike_weather_levels,
      day_type = "all"
    )
    pictures <- function() {
      vapply(c("daily", "monthly", "temperature", "top"),
             function(id) output[[id]]$src, character(1))
    }
    original <- pictures()
    testthat::expect_true(all(nzchar(original)))
    session$setInputs(year = "2012")
    testthat::expect_true(all(pictures() != original))
    testthat::expect_equal(kpi_summary()$days, 366)
    session$setInputs(weather = character(0))
    testthat::expect_error(output$temperature, "No days match")
    session$setInputs(year = "2011", weather = bike_weather_levels)
    testthat::expect_identical(pictures(), original)
    testthat::expect_equal(kpi_summary()$days, 365)
  })
})
