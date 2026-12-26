# Independent references use raw numeric codes, not the transformations under test.
reference_stats <- function(x) {
  c(length(x), if (length(x)) mean(x) else NA_real_, median(x), var(x))
}

testthat::test_that("each season/weather/rider row matches individual raw days", {
  for (year in c("all", "2012")) {
    seasons <- if (year == "all") dashboard$bike_plot_seasons else "Summer"
    d <- dashboard$filter_bike_days(app_days, year, seasons, dashboard$bike_weather_levels, "all")
    joint <- dashboard$summarize_season_weather_riders(d)
    source <- if (year == "all") raw_days else subset(raw_days, yr == 1 & season == 3)
    expected <- t(vapply(seq_len(nrow(joint)), function(i) {
      season <- match(joint$season[i], c("Winter", "Spring", "Summer", "Fall"))
      weather <- match(joint$weather[i], c("Clear", "Mist or cloudy", "Light rain or snow", "Heavy rain or snow"))
      user <- if (joint$user_type[i] == "Casual users") "casual" else "registered"
      reference_stats(source[[user]][source$season == season & source$weathersit == weather])
    }, numeric(4)))
    actual <- as.matrix(joint[c("days", "average", "median", "variance")])
    testthat::expect_equal(unname(actual), unname(expected), tolerance = 1e-10)
    testthat::expect_equal(sum(joint$days), 2 * nrow(source))
    testthat::expect_equal(anyDuplicated(joint[c("season", "weather", "user_type")]), 0L)
  }
})

# Use the codes in day.csv directly to check the app's filters and labels.
reference_tables <- function(source) {
  seasons <- c("Winter", "Spring", "Summer", "Fall")
  weather <- c("Clear", "Mist or cloudy", "Light rain or snow", "Heavy rain or snow")
  days <- c("Weekend or holiday", "Working day")
  riders <- c("Casual users", "Registered users", "Total rentals")

  # Each element of groups is a vector of daily rental counts.
  group_stats <- function(groups, labels, full = FALSE) {
    stats <- as.data.frame(t(vapply(groups, reference_stats, numeric(4))))
    names(stats) <- c("days", "average", "median", "variance")
    if (!full) stats <- stats[c("days", "average")]
    cbind(labels, stats)
  }
  totals <- source$cnt
  by_season <- lapply(1:4, function(i) totals[source$season == i])
  by_weather <- lapply(1:4, function(i) totals[source$weathersit == i])
  by_workday <- lapply(1:0, function(i) totals[source$workingday == i])
  by_condition <- list(totals[source$weathersit == 1], totals[source$weathersit != 1])
  by_rider <- list(source$casual, source$registered, totals)

  season_days <- data.frame(season = seasons)
  for (i in 0:1) {
    season_days[[days[i + 1]]] <- vapply(1:4, function(s) {
      x <- totals[source$season == s & source$workingday == i]
      if (length(x)) mean(x) else NA_real_
    }, numeric(1))
  }
  ranked <- head(source[order(-totals, source$dteday), ], 5)
  top <- data.frame(
    dteday = ranked$dteday, season = seasons[ranked$season],
    weather = weather[ranked$weathersit], day_type = days[ranked$workingday + 1],
    casual = ranked$casual, registered = ranked$registered, cnt = ranked$cnt
  )
  joint <- expand.grid(user_type = riders[1:2], weather = weather, season = seasons,
                       KEEP.OUT.ATTRS = FALSE, stringsAsFactors = FALSE)
  values <- lapply(seq_len(nrow(joint)), function(i) {
    keep <- source$season == match(joint$season[i], seasons) &
            source$weathersit == match(joint$weather[i], weather)
    if (joint$user_type[i] == riders[1]) source$casual[keep] else source$registered[keep]
  })
  list(
    weather_summary = group_stats(by_weather, data.frame(weather), TRUE),
    weather_group_summary = group_stats(by_condition, data.frame(
      weather_group = c("Clear", "Other conditions")), TRUE),
    season_weather_user_summary = group_stats(values, joint[c("season", "weather", "user_type")], TRUE),
    day_type_summary = group_stats(by_workday, data.frame(day_type = rev(days))),
    user_type_summary = group_stats(by_rider, data.frame(user_type = riders)),
    season_summary = group_stats(by_season, data.frame(season = seasons)),
    season_day_type_comparison = season_days,
    top5_days = top
  )
}

testthat::test_that("the dashboard matches the original metrics and all eight CSV files", {
  testthat::expect_identical(dim(app_days), c(731L, 18L))
  testthat::expect_equal(dashboard$rental_kpis(app_days), list(
    days = 731L, total = 3292679, average = 3292679 / 731, median = 4548,
    share = 100 * 2672662 / 3292679
  ), tolerance = 1e-10)
  expected <- reference_tables(raw_days)
  testthat::expect_setequal(unname(dashboard$summary_choices), names(expected))
  for (name in names(expected)) {
    original <- read.csv(file.path(project_dir, "output/tables", paste0(name, ".csv")),
                         check.names = FALSE)
    testthat::expect_equal(plain_table(expected[[name]]), original,
                           tolerance = 1e-10, info = name)
  }
})

testthat::test_that("filter combinations preserve the right daily records and all summaries", {
  cases <- list(
    full = list(source = raw_days),
    year = list(year = "2011", source = subset(raw_days, yr == 0)),
    work = list(day_type = "Working day", source = subset(raw_days, workingday == 1)),
    summer = list(year = "2012", season = "Summer",
                  source = subset(raw_days, yr == 1 & season == 3)),
    mixed = list(season = c("Winter", "Fall"), weather = c("Clear", "Light rain or snow"),
                 day_type = "Weekend or holiday",
                 source = subset(raw_days, season %in% c(1, 4) & weathersit %in% c(1, 3) & workingday == 0)),
    single = list(year = "2012", season = "Summer", weather = "Light rain or snow",
                  source = subset(raw_days, dteday == "2012-07-21")),
    none = list(season = character(), source = raw_days[0, ])
  )
  defaults <- list(year = "all", season = dashboard$bike_plot_seasons,
                   weather = dashboard$bike_weather_levels, day_type = "all")
  for (key in names(cases)) {
    case <- cases[[key]]
    reference <- case$source
    case$source <- NULL
    selected <- do.call(dashboard$filter_bike_days, c(list(data = app_days), modifyList(defaults, case)))
    testthat::expect_equal(as.character(selected$dteday), reference$dteday, info = key)
    expected <- reference_tables(reference)
    actual <- list(
      weather_summary = dashboard$summarize_weather(selected),
      weather_group_summary = dashboard$summarize_weather_groups(selected),
      season_weather_user_summary = dashboard$summarize_season_weather_riders(selected),
      day_type_summary = dashboard$summarize_day_types(selected),
      user_type_summary = dashboard$summarize_riders(selected),
      season_summary = dashboard$summarize_seasons(selected),
      season_day_type_comparison = dashboard$compare_season_day_types(selected),
      top5_days = dashboard$top_rental_days(selected)
    )
    for (name in names(expected)) {
      testthat::expect_equal(plain_table(actual[[name]]), plain_table(expected[[name]]),
                             tolerance = 1e-10, info = paste(key, name))
    }
  }
})

testthat::test_that("ranks break ties by date and preserve small selections", {
  few <- app_days[c(3, 1, 2), ]
  few$cnt <- c(100, 100, 200)
  top <- dashboard$top_rental_days(few)
  testthat::expect_equal(as.character(top$dteday), c("2011-01-02", "2011-01-01", "2011-01-03"))
  testthat::expect_equal(dashboard$top_rental_days(few[3:1, ]), top, ignore_attr = TRUE)
  testthat::expect_equal(dashboard$rental_kpis(few[3:1, ]), dashboard$rental_kpis(few))
  testthat::expect_true(is.na(dashboard$rental_kpis(transform(few, cnt = 0, registered = 0))$share))
})
