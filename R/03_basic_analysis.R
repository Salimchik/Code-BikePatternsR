# Purpose: compare daily rentals and export the results as numeric CSV tables.
# Run this script from the project root, with the .Rproj file open.
# This script loads and prepares its own data, so it can run independently.

# 1. Load shared functions and prepare the original data.
source("R/functions.R", local = TRUE)

bike_raw <- read.csv("data/raw/day.csv")
bike <- prepare_bike_data(bike_raw)

# 2. Compare working days with weekends and holidays.
day_type_summary <- summarize_day_types(bike)

console_group_table(
  title = "BikePatternsR: Rentals by day type",
  group_header = "Day type",
  group_names = day_type_summary$day_type,
  days = day_type_summary$days,
  averages = day_type_summary$average
)

# 3. Compare clear weather (code 1) with all other recorded conditions.
weather_group_summary <- summarize_weather_groups(bike)

console_group_table(
  title = "BikePatternsR: Clear versus other weather",
  group_header = "Weather group",
  group_names = weather_group_summary$weather_group,
  days = weather_group_summary$days,
  averages = weather_group_summary$average,
  medians = weather_group_summary$median,
  variances = weather_group_summary$variance
)

# 4. Compare daily counts for all seasons.
season_summary <- summarize_seasons(bike)

console_group_table(
  title = "BikePatternsR: Rentals by season",
  group_header = "Season",
  group_names = as.character(season_summary$season),
  days = season_summary$days,
  averages = season_summary$average
)

# 5. Summarize each weather category, including categories without days.
weather_summary <- summarize_weather(bike)

console_group_table(
  title = "BikePatternsR: Rentals by weather category",
  group_header = "Weather",
  group_names = as.character(weather_summary$weather),
  days = weather_summary$days,
  averages = weather_summary$average,
  medians = weather_summary$median,
  variances = weather_summary$variance
)

# 6. Apply the same function to the three numeric rental-count columns.
user_type_summary <- summarize_riders(bike)

console_group_table(
  title = "BikePatternsR: Rentals by user type",
  group_header = "User type",
  group_names = user_type_summary$user_type,
  days = user_type_summary$days,
  averages = user_type_summary$average
)

# 7. Compare working days with weekends/holidays within each season.
season_day_type_comparison <- compare_season_day_types(bike)

console_season_comparison(season_day_type_comparison)

# 8. Find the five busiest days. Earlier dates come first when totals tie.
top5_days <- top_rental_days(bike)

console_top_days(top5_days)

# 9. Compare the user types within each season and weather category.
season_weather_user_summary <- summarize_season_weather_riders(bike)

# 10. Export the result tables with their original numeric precision.
# The display helpers add colors and rounding only when printing to the console.
summary_tables <- list(
  day_type_summary = day_type_summary,
  weather_group_summary = weather_group_summary,
  season_summary = season_summary,
  weather_summary = weather_summary,
  user_type_summary = user_type_summary,
  season_day_type_comparison = season_day_type_comparison,
  top5_days = top5_days,
  season_weather_user_summary = season_weather_user_summary
)

dir.create("output/tables", recursive = TRUE, showWarnings = FALSE)

for (table_name in names(summary_tables)) {
  output_path <- file.path("output/tables", paste0(table_name, ".csv"))
  write.csv(
    summary_tables[[table_name]],
    output_path,
    row.names = FALSE,
    na = "NA"
  )
}

console_info("Saved result tables", length(summary_tables))
console_info("Output folder", "output/tables/")
