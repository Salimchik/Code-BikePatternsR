# All typefaces are local. Only the console/PNG version uses the BBC adapter.
dashboard_theme <- function() {
  bslib::bs_theme(
    version = 5, bg = "#F3F7FA", fg = "#243E59",
    primary = "#04707A", secondary = "#113D6E",
    # The Shiny preset otherwise imports a second stylesheet for unused web fonts.
    "web-font-path" = "false",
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
