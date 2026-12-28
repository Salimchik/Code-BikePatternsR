# The eight dashboard charts use the observations, ordering and statistics
# from R/bike_charts.R. Shared interactive controls live in interactive_plots.R.

# Overview: keep dates as dates so zooming uses calendar time, including gaps.
daily_widget <- function(plot, width) {
  d <- plot$data
  dates <- as.character(d$dteday)
  one <- nrow(d) == 1L
  colour <- "#24668A"
  trace <- chart_trace(
    "scatter", dates, d$cnt, dates, "Daily rentals",
    "<b>%{x|%Y-%m-%d}</b><br>%{y:,.0f} rentals", mode = "lines+markers",
    line = list(color = colour, width = 1.7),
    marker = list(color = colour, size = if (one) 10 else if (nrow(d) < 70) 6 else 3)
  )
  x <- chart_axis(zoom = !one, label_gap = 10)
  x$type <- "date"
  # Include both endpoint observations without adding a spurious 2013 tick.
  x$range <- paste(min(d$dteday) - 1, "12:00:00")
  x$range <- c(x$range, paste(max(d$dteday), "12:00:00"))
  x$nticks <- if (width < 490) 4 else if (width < 900) 7 else 10
  x$tickformat <- NULL
  if (one) {
    x$tickvals <- I(dates)
    x$ticktext <- I(dates)
    x$range <- as.character(d$dteday + c(-1, 1))
  }
  y <- chart_axis("Rentals per day", c(0, max(d$cnt) * 1.08), grid = TRUE)
  chart_widget("daily", list(trace), list(xaxis = x, yaxis = y),
               if (one) FALSE else "zoom", margin = c(62, 24, 14, 50))
}

# Each visible month carries its own sample size. NA months interrupt the line.
monthly_widget <- function(plot, width) {
  d <- plot$data
  users <- levels(d$user_type)
  stacked <- width < 730
  traces <- list()
  for (i in seq_along(users)) {
    for (year in names(year_colours)) {
      part <- d[d$user_type == users[i] & d$year == year, ]
      if (all(is.na(part$days))) next
      colour <- year_colours[[year]]
      traces[[length(traces) + 1L]] <- chart_trace(
        "scatter", part$month, part$average_rentals,
        paste(part$month, users[i], sep = "|"), year,
        paste0("<b>%{text}</b><br>", users[i], "<br>%{y:,.2f} per day · n = %{customdata}"),
        panel = i, mode = "lines+markers", connectgaps = FALSE,
        text = I(paste(month.abb[part$month], year)), customdata = I(part$days),
        line = list(color = colour, width = 2, dash = if (year == "2011") "dash" else "solid"),
        marker = list(color = colour, size = 8, symbol = if (year == "2011") "diamond" else "circle")
      )
    }
  }
  ticks <- if (width == 360 || width == 800) seq(1, 12, 2) else 1:12
  x <- chart_axis(range = c(.55, 12.45), ticks = ticks, labels = month.abb[ticks], label_gap = 9)
  y <- chart_axis("Daily average", c(0, max(d$average_rentals, na.rm = TRUE) * 1.1), grid = TRUE)
  right <- y
  if (!stacked) {
    right$showticklabels <- FALSE
    right$title <- NULL
  }
  axes <- chart_grid(if (stacked) 2 else 1, if (stacked) 1 else 2,
                     list(x, x), list(y, right), users, gap_y = .2)
  chart_widget("monthly", traces, axes, margin = c(62, 16, 36, 34))
}

# Chart 3 retains all 16 combinations. Zero is a sample size, not zero rentals.
counts_widget <- function(counts, width) {
  compact <- width < 490
  labels <- if (compact) c("Win", "Spr", "Sum", "Fall") else bike_plot_seasons
  x <- chart_axis(range = c(.5, 4.5), ticks = 1:4, labels = labels)
  # For small selections automatic ticks can suggest a fraction of a day.
  most_days <- max(counts$days)
  y <- chart_axis(if (!compact) "Number of days", c(0, most_days * 1.28),
                  ticks = if (most_days <= 4L) 0:most_days, grid = TRUE)
  if (compact) {
    x$tickfont$size <- 10
    y$tickfont$size <- 10
    y$nticks <- 3
    right <- y
    right$showticklabels <- FALSE
    axes <- chart_grid(2, 2, rep(list(x), 4), list(y, right, y, right),
                       c("Clear", "Mist or cloudy", "Light rain or snow", "Heavy rain or snow"),
                       gap_x = .08, gap_y = .25)
  } else axes <- list(xaxis = x, yaxis = y)

  traces <- lapply(seq_along(bike_weather_levels), function(i) {
    weather <- bike_weather_levels[i]
    d <- counts[counts$weather == weather, ]
    chart_trace(
      "bar", as.integer(d$season), d$days, d$season, weather,
      paste0("<b>%{customdata}</b><br>", weather, "<br>Days: %{y}"),
      panel = if (compact) i else 1L, customdata = I(as.character(d$season)),
      marker = list(color = bike_weather_colors[[weather]]), text = I(as.character(d$days)),
      textposition = "outside", textangle = 0, cliponaxis = FALSE,
      textfont = list(size = if (compact) 11 else 13, color = "#243E59")
    )
  })
  chart_widget("counts", traces, axes, margin = if (compact) c(30, 8, 33, 30) else c(57, 14, 15, 32))
}

# The shared plot uses seeded jitter. ggplot groups rows by panel when drawing,
# while the input table alternates between casual and registered observations.
weather_points_by_panel <- function(plot) {
  d <- plot$data
  layer <- ggplot2::layer_data(plot)
  d$x_position <- NA_real_
  for (i in seq_along(levels(d$user_type))) {
    rows <- as.integer(d$user_type) == i
    coordinates <- layer[as.integer(layer$PANEL) == i, ]
    stopifnot(sum(rows) == nrow(coordinates), all(d$rentals[rows] == coordinates$y),
              all(as.integer(d$weather[rows]) == round(coordinates$x)))
    d$x_position[rows] <- as.numeric(coordinates$x)
  }
  d
}

# Chart 6. The same day is present once per panel. Keep both rental scales fixed.
weather_widget <- function(plot, width) {
  d <- weather_points_by_panel(plot)
  users <- levels(d$user_type)
  stacked <- width < 730
  traces <- lapply(seq_along(users), function(i) {
    part <- d[d$user_type == users[i], ]
    chart_trace(
      "scatter", part$x_position, part$rentals, paste(part$dteday, users[i], sep = "|"), users[i],
      paste0("<b>%{text}</b><br>", users[i], "<br>%{y:,.0f} rentals"),
      panel = i, mode = "markers", text = I(paste(part$dteday, part$weather, sep = " · ")),
      customdata = I(as.character(part$dteday)),
      marker = list(size = 7, opacity = .68,
                    color = I(unname(bike_weather_colors[as.character(part$weather)])))
    )
  })
  ticks <- gsub("\n", "<br>", plot$scales$get_scales("x")$labels, fixed = TRUE)
  x <- chart_axis(range = c(.45, 4.55), ticks = 1:4, labels = ticks)
  if (width < 490) x$tickfont$size <- 10
  y <- chart_axis("Rentals per day", plot$scales$get_scales("y")$limits * 1.04, grid = TRUE)
  y$range[1] <- -.018 * y$range[2]
  right <- y
  if (!stacked) {
    right$title <- NULL
    right$showticklabels <- FALSE
  }
  axes <- chart_grid(if (stacked) 2 else 1, if (stacked) 1 else 2, list(x, x),
                     list(y, right), users, gap_y = .27)
  chart_widget("by_weather", traces, axes, margin = c(62, 10, 34, 58))
}

# Chart 4. A missing weekday keeps its slot and n = 0, with no fabricated bar.
weekday_widget <- function(plot, width) {
  d <- plot$data
  users <- levels(d$user_type)
  traces <- lapply(users, function(user) {
    part <- d[d$user_type == user, ]
    chart_trace(
      "bar", as.integer(part$weekday), part$average_rentals, part$weekday, user,
      paste0("<b>%{text}</b><br>", user, "<br>%{y:,.2f} per day · n = %{customdata}"),
      text = I(as.character(part$weekday)), textposition = "none", customdata = I(part$days),
      marker = list(color = rider_colours[[user]])
    )
  })
  days <- d$days[d$user_type == users[1]]
  sizes <- if (width < 490) paste0("(", days, ")") else paste0("n=", days)
  labels <- paste0(levels(d$weekday), "<br>", sizes)
  x <- chart_axis(range = c(.5, 7.5), ticks = 1:7, labels = labels)
  if (width < 490) x$tickfont$size <- 10
  y <- chart_axis("Daily average", c(0, max(d$average_rentals, na.rm = TRUE) * 1.08), grid = TRUE)
  chart_widget("weekday", traces, list(xaxis = x, yaxis = y), margin = c(62, 12, 14, 44))
}

# Chart 5. Both axes describe the same date. Use its key for clicks and selection,
# even when only one of the two panels has observations.
scatter_widget <- function(plot, width) {
  d <- plot$data
  groups <- levels(d$day_type)
  stacked <- width < 730
  traces <- lapply(seq_along(groups), function(i) {
    part <- d[d$day_type == groups[i], ]
    chart_trace(
      "scatter", part$casual, part$registered, part$dteday, groups[i],
      paste0("<b>%{text}</b><br>", groups[i], "<br>Casual: %{x:,.0f}<br>Registered: %{y:,.0f}"),
      panel = i, mode = "markers", text = I(as.character(part$dteday)),
      marker = list(size = 7, color = "#24668A", opacity = .6),
      selected = list(marker = list(color = "#B65020", opacity = 1)),
      unselected = list(marker = list(opacity = .16))
    )
  })
  x <- chart_axis("Casual rentals", c(0, max(d$casual, 1) * 1.06), zoom = TRUE, label_gap = 10)
  y <- chart_axis("Registered rentals", c(0, max(d$registered, 1) * 1.07), grid = TRUE, zoom = TRUE)
  x2 <- x
  y2 <- y
  x2$matches <- "x"
  y2$matches <- "y"
  if (!stacked) {
    y2$title <- NULL
    y2$showticklabels <- FALSE
  }
  labels <- paste0(groups, " (n = ", as.integer(table(d$day_type)), ")")
  axes <- chart_grid(if (stacked) 2 else 1, if (stacked) 1 else 2,
                     list(x, x2), list(y, y2), labels, gap_y = .25)
  chart_widget("day_scatter", traces, axes, mode = "select", margin = c(62, 21, 33, 58))
}

# Chart 7. A zoom on the temperature axis applies to every panel. Rental
# ranges stay comparable across seasons, independently for each metric.
temperature_widget <- function(plot, width) {
  d <- plot$data
  narrow <- width < 730
  metrics <- levels(d$rental_metric)
  seasons <- levels(d$season)
  counts <- table(d$season[d$rental_metric == metrics[1]])
  titles <- paste0(if (narrow) substr(seasons, 1, 3) else seasons,
                   if (narrow) "<br>n=" else " · n = ", as.integer(counts))
  traces <- x <- y <- list()
  for (row in seq_along(metrics)) {
    metric <- d[d$rental_metric == metrics[row], ]
    high <- max(1, metric$rentals)
    for (col in seq_along(seasons)) {
      panel <- 4 * (row - 1L) + col
      part <- metric[metric$season == seasons[col], ]
      x[[panel]] <- chart_axis(range = c(-.02, 1.02), zoom = TRUE, label_gap = 8)
      x[[panel]]$nticks <- if (narrow) 3 else 5
      x[[panel]]$tickformat <- ".2~f"
      if (panel > 1) x[[panel]]$matches <- "x"
      if (row < 3) x[[panel]]$showticklabels <- FALSE
      if (narrow) x[[panel]]$tickfont$size <- 10
      y[[panel]] <- chart_axis(range = c(-.02, 1.07) * high, grid = TRUE, zoom = TRUE)
      y[[panel]]$nticks <- 4
      if (col == 1) {
        y[[panel]]$title <- list(text = if (narrow) sub(" .*", "", metrics[row]) else metrics[row],
                                font = list(size = if (narrow) 11 else 12), standoff = 6)
      } else {
        y[[panel]]$matches <- if (row == 1) "y" else paste0("y", panel - col + 1L)
        y[[panel]]$showticklabels <- FALSE
      }

      # Even when the selection contains just one season, draw the empty axes.
      groups <- intersect(bike_weather_levels, as.character(part$weather))
      if (!length(groups)) groups <- ""
      for (weather in groups) {
        points <- part[part$weather == weather, ]
        colour <- if (nzchar(weather)) bike_weather_colors[[weather]] else "#687886"
        traces[[length(traces) + 1L]] <- chart_trace(
          "scatter", points$temp, points$rentals, points$dteday, weather,
          paste0("<b>%{text}</b><br>", seasons[col], " · ", weather,
                 "<br>Temperature: %{x:.3f}<br>", metrics[row], ": %{y:,.0f}"),
          panel = panel, mode = "markers", text = I(as.character(points$dteday)),
          marker = list(color = colour, opacity = .68, size = if (narrow) 4 else 6)
        )
      }
    }
  }
  axes <- chart_grid(3, 4, x, y, labels = c(titles, rep("", 8)),
                     gap_x = if (narrow) .035 else .025, gap_y = .075)
  axes$annotations[[5]] <- chart_label(.5, 0, "Normalised temperature (0 to 1)", 12, -51)
  chart_widget("temperature", traces, axes, mode = "zoom",
               margin = c(62, if (narrow) 12 else 18, if (narrow) 48 else 34, 60))
}

# Chart 8. Keep the totals and order fixed when a user highlights one segment.
top_widget <- function(plot, width) {
  d <- plot$data
  users <- levels(d$user_type)
  daily <- d[d$user_type == users[1], ]
  rows <- as.integer(daily$day)
  traces <- lapply(users, function(user) {
    part <- d[d$user_type == user, ]
    chart_trace(
      "bar", part$rentals, as.integer(part$day), part$dteday, user,
      paste0("<b>%{text}</b><br>", user, ": %{x:,.0f}<br>Total: %{customdata:,.0f}"),
      orientation = "h", width = .64, marker = list(color = rider_colours[[user]]),
      text = I(as.character(part$dteday)), textposition = "none", customdata = I(part$cnt)
    )
  })
  x <- chart_axis("Rentals per day", c(0, max(daily$cnt) * if (width < 490) 1.32 else 1.14),
                  grid = TRUE)
  if (width < 490) x$nticks <- 3
  y <- chart_axis(range = if (nrow(daily) == 1) c(0, 2) else c(.5, nrow(daily) + .5),
                  ticks = rows, labels = as.character(daily$dteday), label_gap = 7)
  notes <- lapply(seq_len(nrow(daily)), function(i) {
    list(x = daily$cnt[i], y = rows[i], xref = "x", yref = "y", xanchor = "left",
         showarrow = FALSE, xshift = 4, text = bike_number(daily$cnt[i]),
         font = list(size = 13, color = "#08223D"))
  })
  chart_widget("top", traces, list(xaxis = x, yaxis = y, annotations = notes),
               margin = c(90, 14, 8, 48), bars = "stack")
}
