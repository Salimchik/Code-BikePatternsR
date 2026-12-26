# All typefaces are local. Only the console/PNG version uses the BBC adapter.
dashboard_theme <- function() {
  bslib::bs_theme(
    version = 5, bg = "#F3F7FA", fg = "#243E59",
    primary = "#04707A", secondary = "#113D6E",
    base_font = c("Segoe UI", "system-ui", "Arial", "sans-serif")
  )
}

# Match the offline function signature so every plot can use the same code.
bike_plot_theme <- function(use_bbc = FALSE) {
  ggplot2::theme_minimal(base_size = 11, base_family = "sans") +
    ggplot2::theme(
      panel.grid.major.x = ggplot2::element_blank(),
      panel.grid.major.y = ggplot2::element_line(colour = "#DCE7EF", linewidth = .35),
      panel.grid.minor = ggplot2::element_blank(),
      panel.spacing = grid::unit(13, "pt"),
      plot.background = ggplot2::element_rect(fill = "white", colour = NA),
      plot.margin = ggplot2::margin(8, 12, 4, 8),
      axis.text = ggplot2::element_text(colour = "#395774", size = 10),
      axis.title = ggplot2::element_text(colour = "#395774", size = 10),
      axis.title.y = ggplot2::element_text(margin = ggplot2::margin(r = 7)),
      strip.background = ggplot2::element_rect(fill = "#F0F6FA", colour = NA),
      strip.text = ggplot2::element_text(colour = "#113D6E", face = "bold", size = 10,
                                          margin = ggplot2::margin(5, 5, 5, 5)),
      legend.position = "bottom", legend.text = ggplot2::element_text(size = 10, colour = "#243E59"),
      legend.margin = ggplot2::margin(0, 0, 0, 0),
      legend.key.height = grid::unit(12, "pt")
    )
}

# Keep the original data. Adjust labels and spacing to the card's actual width.
card_plot <- function(plot, width) {
  plot <- plot + ggplot2::labs(title = NULL, subtitle = NULL, caption = NULL)
  if (width < 620) {
    plot <- plot + ggplot2::theme(
      axis.text = ggplot2::element_text(size = if (width < 400) 8 else 9),
      axis.title = ggplot2::element_text(size = 9),
      strip.text = ggplot2::element_text(size = 9),
      legend.text = ggplot2::element_text(size = 9),
      legend.key.width = grid::unit(12, "pt"),
      legend.spacing.x = grid::unit(4, "pt"),
      panel.spacing = grid::unit(7, "pt"),
      plot.margin = ggplot2::margin(5, 6, 4, 4)
    )
  }
  plot
}

# On small screens, distribute the weather key across two rows.
weather_key <- function(width) {
  ggplot2::guide_legend(nrow = if (width < 630) 2 else 1, byrow = TRUE)
}

weather_count_plot <- function(plot, width) {
  # With less than 500 px, make room for three-digit counts above the bars.
  if (width < 500) {
    plot <- ggplot2::ggplot(plot$data, ggplot2::aes(x = season, y = days, fill = weather)) +
      ggplot2::geom_col(width = .65) +
      ggplot2::geom_text(ggplot2::aes(label = days), vjust = -.4, size = 3.2, colour = "#243E59") +
      ggplot2::facet_wrap(ggplot2::vars(weather), ncol = 2, drop = FALSE) +
      ggplot2::scale_fill_manual(values = bike_weather_colors, guide = "none") +
      ggplot2::scale_x_discrete(labels = c("Win", "Spr", "Sum", "Fall")) +
      ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, .28))) +
      ggplot2::labs(x = NULL, y = "Days") + bike_plot_theme()
  } else {
    plot <- plot + ggplot2::guides(fill = weather_key(width))
  }
  card_plot(plot, width)
}
