# Run from the project root to generate the project charts.
source("R/plot_functions.R")

input_path <- "data/processed/bike_clean.csv"
if (!file.exists(input_path)) {
  stop("Prepared data not found. Run source('R/02_clean_data.R') first.")
}

bike_daily <- read.csv(input_path)
bike_daily$dteday <- as.Date(bike_daily$dteday)

figure_dir <- "output/figures"
dir.create(figure_dir, recursive = TRUE, showWarnings = FALSE)

daily_rentals_plot <- plot_daily_rentals(bike_daily)
ggplot2::ggsave(
  file.path(figure_dir, "01_daily_rentals_over_time.png"),
  plot = daily_rentals_plot, width = 10.5, height = 5.5, dpi = 200, bg = "white"
)

monthly_rentals_plot <- plot_monthly_rentals_by_year(bike_daily)
ggplot2::ggsave(
  file.path(figure_dir, "02_monthly_rentals_by_year.png"),
  plot = monthly_rentals_plot, width = 10.5, height = 5.6, dpi = 200, bg = "white"
)

days_plot <- plot_days_by_season_weather(bike_daily)
ggplot2::ggsave(
  file.path(figure_dir, "03_days_by_season_weather.png"),
  plot = days_plot, width = 10.5, height = 5.5, dpi = 200, bg = "white"
)

weekday_rentals_plot <- plot_rentals_by_weekday(bike_daily)
ggplot2::ggsave(
  file.path(figure_dir, "04_average_rentals_by_weekday.png"),
  plot = weekday_rentals_plot, width = 10.5, height = 5.5, dpi = 200, bg = "white"
)

day_type_rentals_plot <- plot_rentals_by_day_type(bike_daily)
ggplot2::ggsave(
  file.path(figure_dir, "05_rentals_by_day_type.png"),
  plot = day_type_rentals_plot, width = 10.5, height = 5.6, dpi = 200, bg = "white"
)

# Export one figure per season. Each figure contains both user types.
for (selected_season in bike_plot_seasons) {
  rentals_plot <- plot_rentals_by_weather(bike_daily, selected_season)
  filename <- paste0("06_rentals_by_weather_", tolower(selected_season), ".png")
  ggplot2::ggsave(
    file.path(figure_dir, filename),
    plot = rentals_plot, width = 10.5, height = 5.6, dpi = 200, bg = "white"
  )
}

temperature_plot <- plot_rentals_by_temperature(bike_daily)
ggplot2::ggsave(
  file.path(figure_dir, "07_rentals_by_temperature.png"),
  plot = temperature_plot, width = 13.5, height = 9.0, dpi = 200, bg = "white"
)

top_days_plot <- plot_top_rental_days(bike_daily)
ggplot2::ggsave(
  file.path(figure_dir, "08_top5_rental_days.png"),
  plot = top_days_plot, width = 10.5, height = 5.5, dpi = 200, bg = "white"
)

cat("BikePatternsR: saved 11 PNG files to ", figure_dir, "/\n", sep = "")
