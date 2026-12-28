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
    session$setInputs(counts_inspect = "Summer")
    testthat::expect_match(output$counts_detail, "Summer.*1 day .*Light rain or snow 1")
    session$setInputs(counts_inspect = "Winter")
    testthat::expect_match(output$counts_detail, "Winter.*0 days.*unchanged")
    testthat::expect_identical(selected_comparison_season(), "Summer")
    # Identify the original observation even after horizontal jitter and zoom.
    session$setInputs("plotly_click-by_weather" = '[{"key":"2012-07-21|Casual users"}]')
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

    # The chart reports the date, independent of pixel density and zoom.
    session$setInputs(
      "plotly_click-daily" = '[{"key":"2012-09-15"}]',
      "plotly_click-top" = '[{"key":"2012-09-15"}]'
    )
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
    widgets <- function() {
      vapply(c("daily", "monthly", "temperature", "top"),
             function(id) as.character(output[[id]]), character(1))
    }
    original <- widgets()
    testthat::expect_true(all(nzchar(original)))
    session$setInputs(year = "2012")
    testthat::expect_true(all(widgets() != original))
    testthat::expect_equal(kpi_summary()$days, 366)
    session$setInputs(weather = character(0))
    testthat::expect_error(output$temperature, "No days match")
    session$setInputs(year = "2011", weather = bike_weather_levels)
    testthat::expect_identical(widgets(), original)
    testthat::expect_equal(kpi_summary()$days, 365)
  })
})

testthat::test_that("day navigation follows filtered dates and resets on selection changes", {
  shiny::testServer(dashboard$bike_server(app_days), {
    session$setInputs(year = "2011", season = bike_plot_seasons,
                      weather = bike_weather_levels, day_type = "Working day", reset = 0)
    session$setInputs(next_day = 1)
    testthat::expect_equal(selected_date(), as.Date("2011-01-03"))
    session$setInputs(previous_day = 1)
    testthat::expect_equal(selected_date(), as.Date("2011-01-03"))

    # The next working day after Friday is Monday, skipping the weekend.
    session$setInputs(daily_inspect = "2011-01-07")
    session$setInputs(next_day = 2)
    testthat::expect_match(output$daily_detail, "2011-01-10.*1,321")
    session$setInputs(previous_day = 2)
    testthat::expect_match(output$daily_detail, "2011-01-07.*1,510")

    session$setInputs(year = "2012", season = "Summer",
                      weather = "Light rain or snow", day_type = "all")
    testthat::expect_null(selected_date())
    testthat::expect_match(output$daily_detail, "2012-07-21.*4,459")
    session$setInputs(weather = character(0))
    testthat::expect_match(output$daily_detail, "Reset filters")
    session$setInputs(reset = 1)
    testthat::expect_match(output$daily_detail, "Select a day")
    session$setInputs(previous_day = 3)
    session$setInputs(next_day = 3)
    testthat::expect_equal(selected_date(), as.Date("2012-12-31"))
  })
})

testthat::test_that("rapid chart filters settle together while reset and downloads stay immediate", {
  shiny::testServer(dashboard$bike_server(app_days), {
    session$setInputs(tab = "overview", year = "all", day_type = "all", reset = 0,
                       season = bike_plot_seasons, weather = bike_weather_levels,
                       summary_name = "weather_summary")
    session$setInputs(year = "2011")
    session$elapse(60)
    session$setInputs(year = "2012")
    session$elapse(80)
    testthat::expect_equal(kpi_summary()$days, 731)
    session$elapse(80)
    testthat::expect_equal(kpi_summary()$days, 366)
    testthat::expect_true(all(format(filtered_data()$dteday, "%Y") == "2012"))

    # Reset during the short wait must discard the pending filter change.
    session$setInputs(season = "Summer")
    session$setInputs(reset = 1)
    testthat::expect_equal(kpi_summary()$days, 731)
    session$elapse(200)
    testthat::expect_equal(kpi_summary()$days, 731)

    # The tab with Download CSV must apply a pending selection immediately.
    session$setInputs(year = "2011", season = bike_plot_seasons)
    session$setInputs(tab = "methods")
    testthat::expect_equal(sum(read.csv(output$download)$days), 365)
    session$setInputs(year = "2012")
    testthat::expect_equal(read.csv(output$download)$days[1], 237)
  })
})
