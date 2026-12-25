# These functions return ggplot objects for PNG export or display in Shiny.
bike_plot_seasons <- c("Winter", "Spring", "Summer", "Fall")
bike_weather_colors <- c(
  "Clear" = "#24668A",
  "Mist or cloudy" = "#687886",
  "Light rain or snow" = "#B65020",
  "Heavy rain or snow" = "#B6BEC5"
)

# Retain all season/weather combinations, including those with zero days.
weather_day_counts <- function(data) {
  data$season <- factor(data$season, levels = bike_plot_seasons)
  data$weather <- factor(data$weather, levels = names(bike_weather_colors))

  data |>
    dplyr::group_by(season, weather, .drop = FALSE) |>
    dplyr::summarize(days = dplyr::n(), .groups = "drop")
}

# Use the same daily observations in the user-type summary and chart 6.
daily_rentals_by_user <- function(data) {
  daily_rentals <- data |>
    dplyr::select(season, weather, casual, registered) |>
    tidyr::pivot_longer(
      cols = c(casual, registered),
      names_to = "user_type",
      values_to = "rentals"
    )
  daily_rentals$season <- factor(daily_rentals$season, levels = bike_plot_seasons)
  daily_rentals$weather <- factor(daily_rentals$weather, levels = names(bike_weather_colors))
  daily_rentals$user_type <- factor(
    daily_rentals$user_type,
    levels = c("casual", "registered"),
    labels = c("Casual users", "Registered users")
  )
  daily_rentals
}

# The subtitle follows the years in the data passed to the plot.
bike_plot_period <- function(data) {
  years <- sort(unique(format(as.Date(data$dteday), "%Y")))
  paste(years, collapse = " and ")
}

# Keep theme changes local to these plots. Use a portable font and restore
# captions, which the BBC theme hides by default.
bike_plot_theme <- function(use_bbc = TRUE) {
  theme <- if (use_bbc && requireNamespace("bbplot", quietly = TRUE)) {
    bbplot::bbc_style()
  } else {
    ggplot2::theme_classic()
  }

  theme + ggplot2::theme(
    text = ggplot2::element_text(family = "sans", colour = "#222222"),
    plot.title = ggplot2::element_text(family = "sans", size = 23, face = "bold"),
    plot.subtitle = ggplot2::element_text(family = "sans", size = 12),
    plot.caption = ggplot2::element_text(
      size = 10, colour = "#414B53", hjust = 0,
      margin = ggplot2::margin(t = 13)
    ),
    plot.title.position = "plot",
    plot.caption.position = "plot",
    axis.title.y = ggplot2::element_text(size = 12, margin = ggplot2::margin(r = 10)),
    axis.text = ggplot2::element_text(size = 11, colour = "#222222"),
    axis.text.x = ggplot2::element_text(margin = ggplot2::margin(t = 6)),
    panel.grid.major.y = ggplot2::element_line(colour = "#E0E4E7", linewidth = 0.35),
    panel.grid.major.x = ggplot2::element_blank(),
    panel.grid.minor = ggplot2::element_blank(),
    legend.position = "bottom",
    legend.text = ggplot2::element_text(family = "sans", size = 11),
    legend.margin = ggplot2::margin(t = 8),
    strip.background = ggplot2::element_rect(fill = "#EEF2F4", colour = NA),
    strip.text = ggplot2::element_text(
      family = "sans", size = 13, face = "bold", colour = "#222222",
      margin = ggplot2::margin(t = 7, b = 7)
    ),
    panel.spacing = grid::unit(16, "pt"),
    plot.margin = ggplot2::margin(20, 24, 16, 20)
  )
}

# Chart 1: draw the original daily totals in chronological order.
plot_daily_rentals <- function(data, use_bbc = TRUE) {
  daily <- data |>
    dplyr::select(dteday, cnt)
  daily$dteday <- as.Date(daily$dteday)
  daily <- daily |>
    dplyr::arrange(dteday)
  subtitle <- if (nrow(daily) == 0L) {
    "No days match the selected filters."
  } else {
    sprintf("%d daily observations across %s", nrow(daily), bike_plot_period(daily))
  }
  # A line needs two observations. Show a point when only one is available.
  daily_layer <- if (sum(!is.na(daily$cnt)) == 1L) {
    ggplot2::geom_point(colour = "#24668A", size = 2, na.rm = TRUE)
  } else {
    ggplot2::geom_line(colour = "#24668A", linewidth = 0.55)
  }

  ggplot2::ggplot(daily, ggplot2::aes(x = dteday, y = cnt)) +
    daily_layer +
    ggplot2::scale_x_date(
      date_breaks = "3 months",
      labels = function(dates) {
        months <- month.abb[as.integer(format(dates, "%m"))]
        paste(months, format(dates, "%Y"), sep = "\n")
      },
      expand = ggplot2::expansion(mult = c(0.01, 0.02))
    ) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0, 0.06)),
      labels = function(values) format(values, big.mark = ",", trim = TRUE, scientific = FALSE)
    ) +
    ggplot2::labs(
      title = "Daily bike rentals over time", subtitle = subtitle,
      x = NULL, y = "Rentals per day",
      caption = "Source: UCI Bike Sharing Dataset (Capital Bikeshare)."
    ) +
    bike_plot_theme(use_bbc)
}

# Chart 2: average the daily counts within each year and calendar month.
plot_monthly_rentals_by_year <- function(data, use_bbc = TRUE, panels_per_row = 2) {
  comparison_years <- c("2011", "2012")
  dates <- as.Date(data$dteday)
  data$year <- format(dates, "%Y")
  data$month <- as.integer(format(dates, "%m"))

  monthly <- data |>
    dplyr::filter(year %in% comparison_years) |>
    dplyr::group_by(year, month) |>
    dplyr::summarize(
      days = dplyr::n(),
      casual = mean(casual, na.rm = TRUE),
      registered = mean(registered, na.rm = TRUE),
      .groups = "drop"
    )

  # Missing months stay blank and interrupt a line after filtering.
  rentals <- monthly |>
    tidyr::complete(year = comparison_years, month = 1:12) |>
    tidyr::pivot_longer(
      cols = c(casual, registered),
      names_to = "user_type", values_to = "average_rentals"
    )
  rentals$user_type <- factor(
    rentals$user_type,
    levels = c("casual", "registered"),
    labels = c("Casual users", "Registered users")
  )
  # Keep points for all observed months; only connect series with two or more.
  line_rentals <- rentals |>
    dplyr::group_by(year, user_type) |>
    dplyr::filter(sum(!is.na(average_rentals)) >= 2L) |>
    dplyr::ungroup()

  caption <- "Source: UCI Bike Sharing Dataset (Capital Bikeshare)."
  subtitle <- "No days match the selected filters."
  if (nrow(monthly) > 0L) {
    subtitle <- "2011 and 2012 compared month by month"
    day_range <- paste(unique(range(monthly$days)), collapse = " to ")
    caption <- if (anyNA(data$casual) || anyNA(data$registered)) {
      paste0("Daily records per month: ", day_range, ". Averages use known counts.\n", caption)
    } else {
      paste0("Days used per monthly average: ", day_range, ".\n", caption)
    }
  }

  ggplot2::ggplot(
    rentals, ggplot2::aes(
      x = month, y = average_rentals, group = year, colour = year
    )
  ) +
    ggplot2::geom_line(data = line_rentals, ggplot2::aes(linetype = year), linewidth = 0.85, na.rm = TRUE) +
    ggplot2::geom_point(size = 1.8, na.rm = TRUE) +
    ggplot2::facet_wrap(
      ggplot2::vars(user_type), ncol = panels_per_row, scales = "fixed"
    ) +
    ggplot2::scale_x_continuous(breaks = 1:12, labels = month.abb) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0, 0.08)),
      labels = function(values) format(values, big.mark = ",", trim = TRUE, scientific = FALSE)
    ) +
    ggplot2::scale_colour_manual(
      values = c("2011" = "#687886", "2012" = "#24668A"),
      limits = comparison_years
    ) +
    ggplot2::scale_linetype_manual(
      values = c("2011" = "dashed", "2012" = "solid"),
      limits = comparison_years
    ) +
    ggplot2::labs(
      title = "Monthly bike rentals by year",
      subtitle = subtitle,
      x = NULL, y = "Average rentals per day",
      colour = NULL, linetype = NULL, caption = caption
    ) +
    bike_plot_theme(use_bbc)
}

# Chart 3: show how many daily observations support each comparison.
plot_days_by_season_weather <- function(data, use_bbc = TRUE) {
  counts <- weather_day_counts(data)
  dodge <- ggplot2::position_dodge(width = 0.86)
  subtitle <- if (nrow(data) == 0L) {
    "No days match the selected filters."
  } else {
    sprintf("%d daily records across %s", sum(counts$days), bike_plot_period(data))
  }

  ggplot2::ggplot(counts, ggplot2::aes(x = season, y = days, group = weather)) +
    ggplot2::geom_col(ggplot2::aes(fill = weather), width = 0.78, position = dodge) +
    ggplot2::geom_text(
      ggplot2::aes(label = days), position = dodge, vjust = -0.55,
      size = 3.6, colour = "#222222"
    ) +
    ggplot2::scale_fill_manual(values = bike_weather_colors, drop = FALSE) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, 0.15))) +
    ggplot2::labs(
      title = "Days by season and weather",
      subtitle = subtitle,
      x = NULL, y = "Number of days", fill = NULL,
      caption = "0 = no days recorded for that combination.\nSource: UCI Bike Sharing Dataset (Capital Bikeshare)."
    ) +
    bike_plot_theme(use_bbc)
}

# Chart 4: compare the two user types within each weekday.
plot_rentals_by_weekday <- function(data, use_bbc = TRUE) {
  weekday_names <- c("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")
  # The dataset codes Sunday as 0. Put it last in the chart.
  data$weekday <- factor(data$weekday, levels = c(1:6, 0), labels = weekday_names)

  by_weekday <- data |>
    dplyr::group_by(weekday, .drop = FALSE) |>
    dplyr::summarize(
      days = dplyr::n(),
      casual = mean(casual, na.rm = TRUE),
      registered = mean(registered, na.rm = TRUE),
      .groups = "drop"
    )

  rentals <- by_weekday |>
    tidyr::pivot_longer(
      cols = c(casual, registered),
      names_to = "user_type", values_to = "average_rentals"
    )
  rentals$user_type <- factor(
    rentals$user_type,
    levels = c("casual", "registered"),
    labels = c("Casual users", "Registered users")
  )

  weekday_labels <- paste0(weekday_names, "\nn = ", by_weekday$days)
  count_note <- if (anyNA(data$casual) || anyNA(data$registered)) {
    "n = number of daily records. Averages use known rental counts."
  } else {
    "n = number of days used for both averages."
  }
  subtitle <- if (nrow(data) == 0L) {
    "No days match the selected filters."
  } else {
    sprintf("Average daily counts across %s", bike_plot_period(data))
  }

  ggplot2::ggplot(
    rentals, ggplot2::aes(x = weekday, y = average_rentals, fill = user_type)
  ) +
    ggplot2::geom_col(position = "dodge", width = 0.76, na.rm = TRUE) +
    ggplot2::scale_x_discrete(limits = weekday_names, labels = weekday_labels) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0, 0.08)),
      labels = function(values) format(values, big.mark = ",", trim = TRUE, scientific = FALSE)
    ) +
    ggplot2::scale_fill_manual(
      values = c("Casual users" = "#B65020", "Registered users" = "#24668A")
    ) +
    ggplot2::labs(
      title = "Bike rentals by day of the week", subtitle = subtitle,
      x = NULL, y = "Average rentals per day", fill = NULL,
      caption = paste0(count_note, "\nSource: UCI Bike Sharing Dataset (Capital Bikeshare).")
    ) +
    bike_plot_theme(use_bbc)
}

# Chart 5: use the two rental counts from the same day for each point.
plot_rentals_by_day_type <- function(data, use_bbc = TRUE, panels_per_row = 2) {
  day_types <- c("Working day", "Weekend or holiday")
  daily <- data |>
    dplyr::select(dteday, day_type, casual, registered)
  daily$day_type <- factor(daily$day_type, levels = day_types)

  counts <- table(daily$day_type)
  panel_labels <- stats::setNames(
    paste0(day_types, " (n = ", as.integer(counts), ")"),
    day_types
  )
  subtitle <- if (nrow(daily) == 0L) {
    "No days match the selected filters."
  } else {
    sprintf("Each dot represents one day. Data from %s.", bike_plot_period(daily))
  }

  number_labels <- function(values) {
    format(values, big.mark = ",", trim = TRUE, scientific = FALSE)
  }

  ggplot2::ggplot(daily, ggplot2::aes(x = casual, y = registered)) +
    ggplot2::geom_point(colour = "#24668A", size = 1.7, alpha = 0.50) +
    ggplot2::facet_wrap(
      ggplot2::vars(day_type), ncol = panels_per_row, scales = "fixed", drop = FALSE,
      labeller = ggplot2::labeller(day_type = panel_labels)
    ) +
    ggplot2::scale_x_continuous(
      limits = c(0, NA), expand = ggplot2::expansion(mult = c(0.018, 0.06)),
      labels = number_labels
    ) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA), expand = ggplot2::expansion(mult = c(0.018, 0.06)),
      labels = number_labels
    ) +
    ggplot2::labs(
      title = "Daily bike rentals by day type", subtitle = subtitle,
      x = "Casual rentals per day", y = "Registered rentals per day",
      caption = "Both panels use the same scales. n = number of days.\nSource: UCI Bike Sharing Dataset (Capital Bikeshare)."
    ) +
    bike_plot_theme(use_bbc) +
    ggplot2::theme(
      axis.title.x = ggplot2::element_text(
        size = 12, margin = ggplot2::margin(t = 10)
      )
    )
}

# Chart 6: show the same days in two panels, with one rental count per dot.
# A fixed jitter seed keeps horizontal point placement stable on each render.
plot_rentals_by_weather <- function(data, selected_season, use_bbc = TRUE,
                                    panels_per_row = 2) {
  if (length(selected_season) != 1L || !selected_season %in% bike_plot_seasons) {
    stop("Choose one season: Winter, Spring, Summer, or Fall.")
  }

  season_data <- data |>
    dplyr::filter(season == selected_season)
  counts <- weather_day_counts(season_data) |>
    dplyr::filter(season == selected_season)

  daily_rentals <- daily_rentals_by_user(season_data)

  weather_axis <- paste0(
    c("Clear", "Mist or\ncloudy", "Light rain\nor snow", "Heavy rain\nor snow"),
    "\nn = ", counts$days
  )
  # Use the same scale for both user types and for every season in the input.
  max_rentals <- max(c(data$casual, data$registered, 1000), na.rm = TRUE)
  y_max <- ceiling(max_rentals / 1000) * 1000
  subtitle <- if (nrow(season_data) == 0L) {
    "No days match the selected filters."
  } else {
    sprintf(
      "%d days across %s. Each dot represents one day in its panel.",
      sum(counts$days), bike_plot_period(season_data)
    )
  }

  ggplot2::ggplot(daily_rentals, ggplot2::aes(x = weather, y = rentals)) +
    ggplot2::geom_jitter(
      ggplot2::aes(colour = weather),
      position = ggplot2::position_jitter(width = 0.21, height = 0, seed = 42),
      size = 1.8, alpha = 0.62, show.legend = FALSE
    ) +
    ggplot2::facet_wrap(
      ggplot2::vars(user_type), ncol = panels_per_row, scales = "fixed", drop = FALSE
    ) +
    ggplot2::scale_x_discrete(
      limits = names(bike_weather_colors), labels = weather_axis, drop = FALSE
    ) +
    ggplot2::scale_y_continuous(
      limits = c(0, y_max),
      # Leave room around points whose rental count is close to zero.
      expand = ggplot2::expansion(mult = c(0.018, 0.04)),
      labels = function(values) format(values, big.mark = ",", trim = TRUE, scientific = FALSE)
    ) +
    ggplot2::scale_colour_manual(
      values = bike_weather_colors, limits = names(bike_weather_colors)
    ) +
    ggplot2::labs(
      title = paste("Daily rentals by weather in", tolower(selected_season)),
      subtitle = subtitle,
      x = NULL, y = "Rentals per day",
      caption = "n = number of days. n = 0 means no observations.\nSource: UCI Bike Sharing Dataset (Capital Bikeshare)."
    ) +
    bike_plot_theme(use_bbc)
}

# Chart 7: show daily values in the same temperature scale for every season.
plot_rentals_by_temperature <- function(data, use_bbc = TRUE) {
  daily <- data |>
    dplyr::select(season, weather, temp, cnt, casual, registered) |>
    tidyr::pivot_longer(
      cols = c(cnt, casual, registered),
      names_to = "rental_metric", values_to = "rentals"
    )
  daily$season <- factor(daily$season, levels = bike_plot_seasons)
  daily$rental_metric <- factor(
    daily$rental_metric, levels = c("cnt", "casual", "registered"),
    labels = c("Total rentals", "Casual users", "Registered users")
  )

  season_counts <- table(factor(data$season, levels = bike_plot_seasons))
  season_labels <- stats::setNames(
    paste0(bike_plot_seasons, " (n = ", as.integer(season_counts), ")"),
    bike_plot_seasons
  )
  observed_weather <- intersect(names(bike_weather_colors), as.character(data$weather))
  subtitle <- if (nrow(data) == 0L) {
    "No days match the selected filters."
  } else {
    sprintf("Each dot represents one day in its panel. Data from %s.", bike_plot_period(data))
  }

  ggplot2::ggplot(daily, ggplot2::aes(x = temp, y = rentals, colour = weather)) +
    ggplot2::geom_point(size = 1.38, alpha = 0.62) +
    ggplot2::facet_grid(
      rows = ggplot2::vars(rental_metric), cols = ggplot2::vars(season),
      scales = "free_y", drop = FALSE,
      labeller = ggplot2::labeller(season = season_labels)
    ) +
    ggplot2::scale_colour_manual(
      values = bike_weather_colors, limits = names(bike_weather_colors),
      breaks = observed_weather
    ) +
    ggplot2::scale_x_continuous(
      limits = c(0, 1), breaks = c(0.2, 0.4, 0.6, 0.8),
      expand = ggplot2::expansion(mult = c(0.02, 0.02))
    ) +
    ggplot2::scale_y_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0.02, 0.07)),
      labels = function(values) format(values, big.mark = ",", trim = TRUE, scientific = FALSE)
    ) +
    ggplot2::guides(colour = ggplot2::guide_legend(override.aes = list(alpha = 1, size = 3))) +
    ggplot2::labs(
      title = "Temperature and daily bike rentals", subtitle = subtitle,
      x = "Normalized temperature (0 to 1)", y = "Rentals per day", colour = NULL,
      caption = paste0(
        "The rental scale is shared within each row. n = number of days in the season.\n",
        "Source: UCI Bike Sharing Dataset (Capital Bikeshare)."
      )
    ) +
    bike_plot_theme(use_bbc) +
    ggplot2::theme(
      axis.title.x = ggplot2::element_text(size = 12, margin = ggplot2::margin(t = 10)),
      strip.text.y = ggplot2::element_text(angle = 0, size = 11, margin = ggplot2::margin(l = 6, r = 6))
    )
}

# Chart 8: rank by the total, then split each day's bar into the two counts.
plot_top_rental_days <- function(data, use_bbc = TRUE) {
  top_days <- data |>
    dplyr::select(dteday, cnt, casual, registered) |>
    dplyr::arrange(dplyr::desc(cnt), dteday) |>
    dplyr::slice_head(n = 5)

  # Discrete y axes place the last level at the top.
  date_labels <- format(as.Date(top_days$dteday), "%Y-%m-%d")
  top_days$day <- factor(date_labels, levels = rev(date_labels))
  parts <- top_days |>
    tidyr::pivot_longer(
      cols = c(casual, registered),
      names_to = "user_type", values_to = "rentals"
    )
  parts$user_type <- factor(
    parts$user_type, levels = c("casual", "registered"),
    labels = c("Casual users", "Registered users")
  )

  subtitle <- if (nrow(top_days) == 0L) {
    "No days match the selected filters."
  } else {
    sprintf("Ranked by total rentals from the daily records for %s", bike_plot_period(data))
  }

  ggplot2::ggplot(parts, ggplot2::aes(x = rentals, y = day, fill = user_type)) +
    ggplot2::geom_col(
      orientation = "y", position = ggplot2::position_stack(reverse = TRUE), width = 0.64
    ) +
    ggplot2::geom_text(
      data = top_days,
      ggplot2::aes(x = cnt, y = day, label = format(cnt, big.mark = ",", trim = TRUE)),
      inherit.aes = FALSE, hjust = -0.2, size = 4, colour = "#222222"
    ) +
    ggplot2::scale_fill_manual(
      values = c("Casual users" = "#B65020", "Registered users" = "#24668A"),
      limits = c("Casual users", "Registered users")
    ) +
    ggplot2::scale_x_continuous(
      limits = c(0, NA),
      expand = ggplot2::expansion(mult = c(0, 0.14)),
      labels = function(values) format(values, big.mark = ",", trim = TRUE, scientific = FALSE)
    ) +
    ggplot2::labs(
      title = "Top 5 days for bike rentals", subtitle = subtitle,
      x = "Rentals per day", y = NULL, fill = NULL,
      caption = "Source: UCI Bike Sharing Dataset (Capital Bikeshare)."
    ) +
    bike_plot_theme(use_bbc) +
    ggplot2::theme(
      axis.title.x = ggplot2::element_text(size = 12, margin = ggplot2::margin(t = 10)),
      panel.grid.major.x = ggplot2::element_line(colour = "#E0E4E7", linewidth = 0.35),
      panel.grid.major.y = ggplot2::element_blank()
    )
}
