# Check what the browser receives. The source CSV supplies the expected values.
testthat::test_that("the eight widgets have keys, tooltips and one local Plotly library", {
  ui <- dashboard$bike_ui()
  deps <- htmltools::resolveDependencies(htmltools::findDependencies(ui))
  testthat::expect_equal(sum(vapply(deps, function(x) x$name == "plotly-main", logical(1))), 1L)
  html <- as.character(ui)
  testthat::expect_equal(lengths(regmatches(html, gregexpr("class=\"chart-controls\"", html))), 8L)
  testthat::expect_equal(lengths(regmatches(html, gregexpr('aria-describedby="chart_keys ', html))), 8L)

  shiny::testServer(dashboard$bike_server(app_days), {
    session$setInputs(year = "all", day_type = "all", weather = bike_weather_levels,
                      season = bike_plot_seasons)
    ids <- c("daily", "monthly", "counts", "weekday", "day_scatter", "by_weather", "temperature", "top")
    for (id in ids) {
      widget <- jsonlite::fromJSON(output[[id]], simplifyVector = FALSE)$x
      testthat::expect_identical(widget$source, id)
      testthat::expect_true(all(vapply(widget$data, function(trace) {
        length(trace$x) == length(trace$y) && length(trace$key) == length(trace$x) &&
          nzchar(trace$hovertemplate)
      }, logical(1))), info = id)
      # No per-hover Shiny event or re-computation of the R summaries.
      events <- c("plotly_click", if (id == "day_scatter") "plotly_selected")
      testthat::expect_identical(unlist(widget$shinyEvents), events)
    }
  })
})

testthat::test_that("daily, monthly and weekday charts preserve samples, dates and gaps", {
  daily <- dashboard$daily_widget(dashboard$plot_daily_rentals(app_days, FALSE), 360)
  line <- daily$x$data[[1]]
  testthat::expect_identical(as.character(line$key), raw_days$dteday)
  testthat::expect_equal(as.numeric(line$y), raw_days$cnt)
  testthat::expect_equal(as.character(line$key[which.max(line$y)]), "2012-09-15")

  # Remove February. Both curves must contain a break, not a zero or an interpolated value.
  keep <- raw_days$mnth != 2 & raw_days$yr == 0
  plot <- dashboard$plot_monthly_rentals_by_year(app_days[keep, ], FALSE)
  monthly <- dashboard$monthly_widget(plot, 1000)$x$data
  testthat::expect_length(monthly, 2)
  testthat::expect_true(all(vapply(monthly, function(t) {
    !t$connectgaps && is.na(t$y[2]) && is.na(t$customdata[2]) && t$name == "2011"
  }, logical(1))))
  jan <- raw_days$yr == 0 & raw_days$mnth == 1
  testthat::expect_equal(as.numeric(monthly[[1]]$y[1]), mean(raw_days$casual[jan]))
  testthat::expect_equal(as.numeric(monthly[[2]]$y[1]), mean(raw_days$registered[jan]))
  testthat::expect_equal(as.numeric(monthly[[1]]$customdata[1]), sum(jan))

  weekly <- dashboard$weekday_widget(dashboard$plot_rentals_by_weekday(app_days, FALSE), 360)
  monday <- raw_days$weekday == 1
  testthat::expect_equal(as.character(weekly$x$data[[1]]$key[1]), "Mon")
  testthat::expect_equal(as.numeric(weekly$x$data[[1]]$y[1]), mean(raw_days$casual[monday]))
  testthat::expect_equal(as.numeric(weekly$x$data[[2]]$customdata[1]), sum(monday))
})

testthat::test_that("jitter, panel order and linked scales preserve the same calendar days", {
  counts <- dashboard$weather_day_counts(app_days)
  bars <- dashboard$counts_widget(counts, 360)$x$data
  testthat::expect_equal(vapply(bars, function(t) sum(t$y), numeric(1)), c(463, 247, 21, 0))
  testthat::expect_true(all(vapply(bars, function(t) length(t$x) == 4L, logical(1))))
  one <- dashboard$weather_day_counts(app_days[1, ])
  for (width in c(360, 1000)) {
    axis <- dashboard$counts_widget(one, width)$x$layout$yaxis
    testthat::expect_equal(as.numeric(axis$tickvals), c(0, 1))
  }
  weather <- dashboard$plot_rentals_by_weather(app_days, "Summer", FALSE)
  panels <- dashboard$weather_widget(weather, 1000)$x$data
  summer <- raw_days[raw_days$season == 3, ]
  for (i in 1:2) {
    testthat::expect_equal(as.character(panels[[i]]$customdata), summer$dteday)
    testthat::expect_equal(round(as.numeric(panels[[i]]$x)), summer$weathersit)
    testthat::expect_equal(as.numeric(panels[[i]]$y), summer[[c("casual", "registered")[i]]])
  }
  scatter <- dashboard$scatter_widget(dashboard$plot_rentals_by_day_type(app_days, FALSE), 360)
  testthat::expect_equal(vapply(scatter$x$data, function(t) length(t$key), integer(1)), c(500, 231))
  testthat::expect_identical(scatter$x$layout$xaxis2$matches, "x")
  testthat::expect_identical(scatter$x$layout$yaxis2$matches, "y")
  testthat::expect_setequal(unlist(lapply(scatter$x$data, function(t) as.character(t$key))), raw_days$dteday)
})

testthat::test_that("each temperature mark and peak segment maps to the original daily value", {
  plot <- dashboard$plot_rentals_by_temperature(app_days, FALSE)
  grid <- dashboard$temperature_widget(plot, 1000)$x
  testthat::expect_equal(sum(grepl("^xaxis", names(grid$layout))), 12L)
  testthat::expect_equal(sum(vapply(grid$data, function(t) length(t$key), integer(1))), 2193L)
  # Read each panel by its axis name, independently of trace order.
  for (row in 1:3) {
    metric <- c("cnt", "casual", "registered")[row]
    axes <- paste0("y", 4 * (row - 1) + 1:4)
    if (row == 1L) axes[1] <- "y"
    traces <- Filter(function(t) t$yaxis %in% axes, grid$data)
    dates <- unlist(lapply(traces, function(t) as.character(t$key)))
    index <- match(dates, raw_days$dteday)
    testthat::expect_equal(sort(index), seq_len(nrow(raw_days)))
    testthat::expect_equal(unlist(lapply(traces, function(t) as.numeric(t$x))), raw_days$temp[index])
    testthat::expect_equal(unlist(lapply(traces, function(t) as.numeric(t$y))), raw_days[[metric]][index])
  }
  top <- dashboard$top_widget(dashboard$plot_top_rental_days(app_days, FALSE), 360)$x
  rank <- head(order(-raw_days$cnt, raw_days$dteday), 5)
  testthat::expect_identical(top$layout$barmode, "stack")
  testthat::expect_equal(as.character(top$data[[1]]$key), raw_days$dteday[rank])
  testthat::expect_equal(as.numeric(top$data[[1]]$x), raw_days$casual[rank])
  testthat::expect_equal(as.numeric(top$data[[2]]$x), raw_days$registered[rank])
  testthat::expect_equal(as.numeric(top$data[[1]]$customdata), raw_days$cnt[rank])
})

testthat::test_that("point, keyboard and multi-day selections stay local and reset safely", {
  shiny::testServer(dashboard$bike_server(app_days), {
    session$setInputs(year = "all", season = bike_plot_seasons, weather = bike_weather_levels,
                      day_type = "all", reset = 0, summary_name = "weather_summary")
    initial <- selected_table()
    session$setInputs(counts_inspect = "Winter", monthly_inspect = "5|Registered users",
                      weekday_inspect = "Mon", temperature_inspect = "2012-09-15")
    testthat::expect_equal(selected_comparison_season(), "Winter")
    testthat::expect_match(output$monthly_detail, "May.*3,379.71.*4,891.29")
    testthat::expect_match(output$weekday_detail, "Mon.*n = 105")
    testthat::expect_match(output$temperature_detail, "2012-09-15.*8,714")
    # Include a duplicate key and a date outside the dataset.
    session$setInputs("plotly_selected-day_scatter" = paste0(
      '[{"key":"2011-01-01"},{"key":"2011-01-02"},',
      '{"key":"2011-01-01"},{"key":"2000-01-01"}]'
    ))
    testthat::expect_match(output$day_scatter_detail, "2 days selected.*893.00")
    testthat::expect_identical(selected_table(), initial)
    testthat::expect_equal(kpi_summary()$days, 731L)
    session$setInputs(chart_reset = "day_scatter")
    testthat::expect_match(output$day_scatter_detail, "Select a day")
    testthat::expect_match(output$weekday_detail, "Mon")
    session$setInputs(year = "2012", season = "Summer", weather = "Light rain or snow")
    session$setInputs(daily_inspect = "2011-01-01")
    testthat::expect_null(selected_date())
    session$setInputs(daily_inspect = "2012-07-21")
    testthat::expect_match(output$daily_detail, "2012-07-21.*4,459")
    for (id in c("daily", "temperature", "top")) {
      traces <- jsonlite::fromJSON(output[[id]], simplifyVector = FALSE)$x$data
      marks <- Filter(function(t) length(t$x) > 0, traces)
      testthat::expect_true(length(marks) > 0 && all(vapply(marks, function(t) {
        is.list(t$x) && length(t$x) == 1L && identical(t$key[[1]], "2012-07-21")
      }, logical(1))), info = id)
    }
    session$setInputs(weather = character(0))
    for (id in c("daily", "monthly", "counts", "weekday", "day_scatter", "by_weather", "temperature", "top")) {
      testthat::expect_error(output[[id]], "No days match")
    }
    session$setInputs(reset = 1)
    testthat::expect_null(selected_date())
    testthat::expect_identical(selected_table(), initial)
    testthat::expect_equal(output$total, "3,292,679")
  })
})
