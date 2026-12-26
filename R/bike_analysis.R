# Pure transformations shared by the console scripts and interactive views.
# Each row represents one calendar day, including after filtering.
bike_plot_seasons <- c("Winter", "Spring", "Summer", "Fall")
bike_weather_levels <- c("Clear", "Mist or cloudy", "Light rain or snow", "Heavy rain or snow")

# Input: the original bike data frame with numeric category codes.
# Output: a prepared data frame. The original input object stays unchanged.
prepare_bike_data <- function(data) {
  # Convert date strings such as "2011-01-01" into Date values.
  data$dteday <- as.Date(data$dteday)

  # Match each season code to its label using the dataset's codebook.
  data$season <- factor(
    data$season,
    levels = c(1, 2, 3, 4),
    labels = bike_plot_seasons
  )

  # Preserve workingday and add a separate column with readable labels.
  data$day_type <- factor(
    data$workingday,
    levels = c(0, 1),
    labels = c("Weekend or holiday", "Working day")
  )

  # Preserve weathersit and add readable weather labels.
  # A factor can include categories that have no observations in this file.
  data$weather <- factor(
    data$weathersit,
    levels = c(1, 2, 3, 4),
    labels = bike_weather_levels
  )

  # The source is already tidy: one observation (day) per row.
  # Arrange the prepared rows in date order without dropping observations.
  data <- data |>
    dplyr::arrange(dteday)

  # 'data' is local to this function. Return it so the caller can save it.
  return(data)
}

# Input: a numeric vector of rental counts, such as bike$cnt.
# Output: its mean, or a numeric NA if no observed counts are available.
average_rentals <- function(rentals) {
  # Reject text and other nonnumeric input with a clear error message.
  if (!is.numeric(rentals)) {
    stop("Rental counts must be numeric.")
  }

  # An empty group or an entirely missing group has no calculable average.
  # Return NA rather than zero: zero would mean there really were no rentals.
  if (length(rentals) == 0 || all(is.na(rentals))) {
    return(NA_real_)
  }

  # Ignore missing counts only for this calculation; do not delete data rows.
  return(mean(rentals, na.rm = TRUE))
}

# Summarize the known daily rental counts for one group.
summarize_rentals <- function(rentals) {
  # Reuse the same input validation and missing-value policy as the average.
  average <- average_rentals(rentals)
  observed <- rentals[!is.na(rentals)]
  n <- length(observed)

  median <- if (n > 0L) as.double(stats::median(observed)) else NA_real_
  # Sample variance uses n - 1, so it requires at least two observations.
  variance <- if (n > 1L) stats::var(observed) else NA_real_

  return(list(n = n, average = average, median = median, variance = variance))
}

# Keep empty factor levels and count daily records, even if a rental count is missing.
summarize_rentals_by_group <- function(data, rental_column, ...) {
  data |>
    dplyr::group_by(..., .drop = FALSE) |>
    dplyr::summarize({
      statistics <- summarize_rentals({{ rental_column }})
      data.frame(
        days = dplyr::n(),
        average = statistics$average,
        median = statistics$median,
        variance = statistics$variance
      )
    }, .groups = "drop")
}

# Retain all season/weather combinations, including those with zero days.
weather_day_counts <- function(data) {
  data$season <- factor(data$season, levels = bike_plot_seasons)
  data$weather <- factor(data$weather, levels = bike_weather_levels)

  data |>
    dplyr::group_by(season, weather, .drop = FALSE) |>
    dplyr::summarize(days = dplyr::n(), .groups = "drop")
}

# Use the same daily observations in the user-type summary and chart 6.
daily_rentals_by_user <- function(data) {
  daily_rentals <- data |>
    # Keep the observation key when present for interactive point details.
    dplyr::select(dplyr::any_of("dteday"), season, weather, casual, registered) |>
    tidyr::pivot_longer(
      cols = c(casual, registered),
      names_to = "user_type",
      values_to = "rentals"
    )
  daily_rentals$season <- factor(daily_rentals$season, levels = bike_plot_seasons)
  daily_rentals$weather <- factor(daily_rentals$weather, levels = bike_weather_levels)
  daily_rentals$user_type <- factor(
    daily_rentals$user_type,
    levels = c("casual", "registered"),
    labels = c("Casual users", "Registered users")
  )
  daily_rentals
}

# Compare working days with weekends and holidays.
summarize_day_types <- function(bike) {
  # |> passes the table to the next function; filter() selects matching rows.
  working_days <- bike |>
    dplyr::filter(workingday == 1)
  days_off <- bike |>
    dplyr::filter(workingday == 0)

  average_working <- average_rentals(working_days$cnt)
  average_day_off <- average_rentals(days_off$cnt)

  data.frame(
    day_type = c("Working day", "Weekend or holiday"),
    days = c(nrow(working_days), nrow(days_off)),
    average = c(average_working, average_day_off)
  )
}

# Compare clear weather (code 1) with all other recorded conditions.
summarize_weather_groups <- function(bike) {
  # Calculate each statistic from daily observations within the pooled group.
  bike |>
    dplyr::filter(!is.na(weathersit)) |>
    dplyr::mutate(weather_group = factor(
      dplyr::if_else(weathersit == 1, "Clear", "Other conditions"),
      levels = c("Clear", "Other conditions")
    )) |>
    summarize_rentals_by_group(cnt, weather_group)
}

# Retain all four seasons, including those outside the selection.
summarize_seasons <- function(bike) {
  # n() counts the days in each group; average_rentals() computes its mean.
  # .groups = "keep" makes grouping explicit; ungroup() then removes it.
  bike |>
    dplyr::group_by(season, .drop = FALSE) |>
    dplyr::summarize(
      days = dplyr::n(),
      average = average_rentals(cnt),
      .groups = "keep"
    ) |>
    dplyr::ungroup() |>
    dplyr::arrange(season)
}

# Summarize each weather category, including categories without days.
summarize_weather <- function(bike) {
  bike |>
    summarize_rentals_by_group(cnt, weather)
}

# Apply the same function to the three numeric rental-count columns.
summarize_riders <- function(bike) {
  # Exclude dates and factors: apply() converts this table to a matrix.
  rental_columns <- bike |>
    dplyr::select(casual, registered, cnt)

  # MARGIN = 2 applies the function to columns (MARGIN = 1 would use rows).
  # FUN receives the function itself, so there are no parentheses after its name.
  # apply() on an empty data frame can lose the numeric column types.
  average_by_user_type <- if (nrow(rental_columns)) {
    apply(rental_columns, MARGIN = 2, FUN = average_rentals)
  } else {
    rep(NA_real_, 3)
  }

  # These are average daily rental counts, not counts of unique people.
  data.frame(
    user_type = c("Casual users", "Registered users", "Total rentals"),
    days = rep(nrow(bike), 3),
    average = as.numeric(average_by_user_type)
  )
}

# Compare working days with weekends/holidays within each season.
compare_season_day_types <- function(bike) {
  # Each observation in this summary is one season/day-type combination.
  season_day_type_summary <- bike |>
    dplyr::group_by(season, day_type, .drop = FALSE) |>
    dplyr::summarize(
      days = dplyr::n(),
      average = average_rentals(cnt),
      .groups = "keep"
    ) |>
    dplyr::ungroup()

  # pivot_wider() turns day-type values into side-by-side columns.
  # Only season identifies a row; days must not become another identifier.
  season_day_type_summary |>
    dplyr::select(season, day_type, average) |>
    tidyr::pivot_wider(
      id_cols = season,
      names_from = day_type,
      values_from = average
    ) |>
    dplyr::select(season, `Weekend or holiday`, `Working day`) |>
    dplyr::arrange(season)
}

# The top-days table and chart 8 share the same ranking rule.
rank_rental_days <- function(bike) {
  bike |>
    dplyr::arrange(dplyr::desc(cnt), dteday) |>
    dplyr::slice_head(n = 5)
}

# Find the five busiest days. Earlier dates come first when totals tie.
top_rental_days <- function(bike) {
  rank_rental_days(bike) |>
    dplyr::select(dteday, season, weather, day_type, casual, registered, cnt)
}

# Compare the user types within each season and weather category.
summarize_season_weather_riders <- function(bike) {
  # The day counts match chart 3. Chart 6 plots the same daily rental values.
  bike |>
    daily_rentals_by_user() |>
    summarize_rentals_by_group(rentals, season, weather, user_type)
}
