# Offline entry point. The interactive app supplies a different theme.
source("R/bike_analysis.R", local = TRUE)
source("R/bike_charts.R", local = TRUE)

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
