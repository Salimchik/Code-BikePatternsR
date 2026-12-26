# Reuse the shared graphics. These small adaptations depend on the available
# screen space and never change the statistics or the exported PNGs.

daily_card_plot <- function(plot, width) {
  dates <- plot$data$dteday
  count <- min(length(dates), if (width < 510) 4L else if (width < 820) 6L else 9L)
  # Use actual dates for short or sparse selections. One day needs one tick.
  limits <- range(dates)
  ticks <- unique(round(seq(as.numeric(limits[1]), as.numeric(limits[2]), length.out = count)))
  dates_axis <- plot$scales$get_scales("x")
  # Reserve room for the last two-line label even on a narrow phone.
  dates_axis$expand <- ggplot2::expansion(mult = c(.02, if (width < 550) .10 else .035))
  dates_axis$breaks <- as.Date(ticks, origin = "1970-01-01")
  dates_axis$labels <- function(x) {
    paste(format(x, "%d"), month.abb[as.integer(format(x, "%m"))], sep = " ") |>
      paste(format(x, "%Y"), sep = "\n")
  }
  card_plot(plot, width)
}

monthly_card_plot <- function(plot, width) {
  years <- unique(plot$data$year[!is.na(plot$data$days)])
  if (length(years) < 2) {
    plot <- plot + ggplot2::guides(colour = "none", linetype = "none")
  }
  if (width < 430 || (width >= 730 && width < 820)) {
    axis <- plot$scales$get_scales("x")
    axis$breaks <- seq(1, 12, 2)
    axis$labels <- month.abb[axis$breaks]
  }
  card_plot(plot, width)
}

temperature_card_plot <- function(plot, width) {
  if (width < 700) {
    # Keep one shared y scale per metric and all four seasons on narrow screens.
    n <- table(plot$data$season[plot$data$rental_metric == "Total rentals"])
    seasons <- stats::setNames(paste0(substr(names(n), 1, 3), "\nn=", n), names(n))
    metrics <- c("Total rentals" = "Total", "Casual users" = "Casual",
                 "Registered users" = "Registered")
    plot <- plot +
      ggplot2::facet_grid(
        rows = ggplot2::vars(rental_metric), cols = ggplot2::vars(season),
        scales = "free_y", drop = FALSE,
        labeller = ggplot2::labeller(season = seasons, rental_metric = metrics)
      ) +
      ggplot2::theme(strip.text.y = ggplot2::element_text(angle = -90, size = 9),
                     axis.title.y = ggplot2::element_blank()) +
      ggplot2::labs(x = "Normalised temperature (0 to 1)")
    axis <- plot$scales$get_scales("x")
    axis$breaks <- c(.2, .8)
    axis$labels <- c(".2", ".8")
  }
  legend <- ggplot2::guide_legend(nrow = if (width < 480) 2 else 1, byrow = TRUE,
                                   override.aes = list(alpha = 1, size = 3))
  card_plot(plot + ggplot2::guides(colour = legend), width)
}

weekday_card_plot <- function(plot, width) {
  if (width < 510) {
    axis <- plot$scales$get_scales("x")
    axis$labels <- sub("n = ", "", axis$labels, fixed = TRUE)
    plot <- plot + ggplot2::labs(x = "Weekday and number of days")
  }
  card_plot(plot, width)
}

top_card_plot <- function(plot, width) {
  if (width < 580) {
    # Room for four-digit labels beside the longest bar.
    axis <- plot$scales$get_scales("x")
    axis$expand <- ggplot2::expansion(mult = c(0, .35))
    axis$breaks <- function(x) pretty(x, n = 3)
  }
  card_plot(plot, width)
}
