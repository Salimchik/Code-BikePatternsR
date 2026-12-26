# Keep these names exactly aligned with the eight CSV files from 03_basic_analysis.R.
summary_choices <- c(
  "Weather" = "weather_summary",
  "Clear vs other weather" = "weather_group_summary",
  "Season, weather and rider type" = "season_weather_user_summary",
  "Day type" = "day_type_summary",
  "Rider type" = "user_type_summary",
  "Season" = "season_summary",
  "Season and day type" = "season_day_type_comparison",
  "Top 5 days" = "top5_days"
)

# Unchecking every box intentionally matches no days. Never drop factor levels:
# a weather category with zero matching dates is still a valid comparison.
filter_bike_days <- function(data, year, season, weather, day_type) {
  keep <- data$season %in% season & data$weather %in% weather
  if (year != "all") keep <- keep & format(data$dteday, "%Y") == year
  if (day_type != "all") keep <- keep & data$day_type == day_type
  data[keep, , drop = FALSE]
}

# Count trips across all days before calculating the registered share.
rental_kpis <- function(data) {
  stats <- summarize_rentals(data$cnt)
  total <- sum(data$cnt)
  list(
    days = nrow(data), total = total, average = stats$average, median = stats$median,
    share = if (total > 0) 100 * sum(data$registered) / total else NA_real_
  )
}

# Match the number style used in the original console reports.
bike_number <- function(value, digits = 0) {
  if (is.na(value)) return("No data")
  formatC(value, format = "f", digits = digits, big.mark = ",", decimal.mark = ".")
}

day_details <- function(day) {
  if (!nrow(day)) return("Select a day on the chart to see its rental counts.")
  paste0(
    format(day$dteday, "%Y-%m-%d"), "  \u00b7  ", bike_number(day$cnt), " rentals  \u00b7  ",
    bike_number(day$casual), " casual  \u00b7  ", bike_number(day$registered),
    " registered  \u00b7  ", day$weather, "  \u00b7  ", day$day_type
  )
}

# Shared by the browser and the local download handler. Keep full precision.
write_bike_csv <- function(data, path) {
  write.csv(data, path, row.names = FALSE, na = "NA")
}
