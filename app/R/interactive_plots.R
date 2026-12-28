# Plotly draws the observations prepared by the shared chart functions.
# I() keeps a one-day vector as a JSON array, even if it has only one value.
rider_colours <- c("Casual users" = "#B65020", "Registered users" = "#24668A")
year_colours <- c("2011" = "#687886", "2012" = "#24668A")

# The separate HTML key supports touch, focus and keyboard activation.
chart_controls <- function(id, title, series = NULL, modes = NULL, focus = FALSE) {
  key <- lapply(names(series), function(name) {
    tags$button(
      type = "button", class = "chart-key", `data-series` = name,
      `data-effect` = if (focus) "focus" else "toggle",
      `aria-pressed` = if (focus) "false" else "true",
      title = paste(if (focus) "Highlight" else "Show or hide", name),
      span(class = paste("swatch", if (id == "monthly") "line-key"),
           style = paste0("--series:", series[[name]]), `aria-hidden` = "true"),
      name
    )
  })
  actions <- lapply(names(modes), function(label) {
    tool <- modes[[label]]
    tip <- switch(tool,
      zoom = "Drag across a region to zoom in",
      pan = "Drag to move the visible range",
      select = "Draw a rectangle around days to compare",
      lasso = "Draw a loop around days to compare"
    )
    tags$button(type = "button", class = "chart-mode", `data-mode` = tool, title = tip,
                `aria-pressed` = "false", bike_icon(tool, 15), label)
  })
  div(class = "chart-controls", role = "group", `aria-label` = paste(title, "controls"),
      span(class = "visually-hidden chart-reading", role = "status", `aria-atomic` = "true"),
      if (length(key)) div(class = "chart-keys", key),
      div(class = "chart-actions", actions,
          tags$button(type = "button", class = "chart-reset",
                      title = "Clear this chart's selection, zoom and series changes",
                      bike_icon("reset", 15), "Reset view")))
}

chart_axis <- function(title = NULL, range = NULL, ticks = NULL, labels = NULL,
                       grid = FALSE, zoom = FALSE, label_gap = 0) {
  list(type = "linear", fixedrange = !zoom, showgrid = grid,
       gridcolor = "#DFE9F0", zeroline = FALSE, automargin = FALSE,
       # Transparent ticks separate the first x label from the y-axis zero.
       ticks = if (label_gap > 0) "outside" else "", ticklen = label_gap, tickcolor = "transparent",
       tickfont = list(size = 12, color = "#395774"), tickangle = 0,
       tickformat = ",~f", nticks = 5, range = range,
       tickvals = if (!is.null(ticks)) I(ticks),
       ticktext = if (!is.null(labels)) I(labels),
       title = if (!is.null(title)) list(text = title, font = list(size = 12), standoff = 8))
}

# Explicit domains let mobile panels stack without changing the axes or the data.
# Each row runs from top to bottom. Plotly measures vertical space from below.
chart_grid <- function(rows, cols, x, y, labels = NULL, gap_x = .065, gap_y = .24) {
  result <- list()
  notes <- list()
  for (i in seq_len(rows * cols)) {
    col <- (i - 1L) %% cols
    row <- (i - 1L) %/% cols
    suffix <- if (i == 1L) "" else i
    xa <- x[[i]]
    ya <- y[[i]]
    xa$anchor <- paste0("y", suffix)
    ya$anchor <- paste0("x", suffix)
    left <- col * (1 + gap_x) / cols
    upper <- 1 - row * (1 + gap_y) / rows
    xa$domain <- c(left, (col + 1) * (1 + gap_x) / cols - gap_x)
    ya$domain <- c(max(0, 1 - (row + 1) * (1 + gap_y) / rows + gap_y), upper)
    result[[paste0("xaxis", suffix)]] <- xa
    result[[paste0("yaxis", suffix)]] <- ya
    if (length(labels) && nzchar(labels[i])) {
      notes[[length(notes) + 1L]] <- chart_label(mean(xa$domain), upper, labels[i])
    }
  }
  result$annotations <- notes
  result
}

chart_label <- function(x, y, text, size = 13, shift = 7) {
  list(x = x, y = y, xref = "paper", yref = "paper", showarrow = FALSE,
       xanchor = "center", yanchor = "bottom", yshift = shift, text = text,
       font = list(color = "#113D6E", size = size))
}

# Use a meaningful observation key rather than a trace or point number.
chart_trace <- function(type, x, y, key, name, hover, panel = 1L, ...) {
  suffix <- if (panel == 1L) "" else panel
  list(type = type, x = I(unname(x)), y = I(unname(y)), key = I(as.character(key)),
       xaxis = paste0("x", suffix), yaxis = paste0("y", suffix),
       name = name, legendgroup = name, showlegend = FALSE,
       hovertemplate = paste0(hover, "<extra></extra>"), ...)
}

# Keep hover and zoom in the browser. Only explicit picks and the rider
# selection need a trip to R. Preloading the bundle in the UI avoids a webR race.
chart_widget <- function(id, traces, axes, mode = FALSE, margin = c(62, 18, 30, 48),
                         bars = "group") {
  layout <- c(axes, list(
    showlegend = FALSE, hovermode = "closest", hoverdistance = 24, dragmode = mode,
    barmode = bars, bargap = .22, separators = ".,",
    paper_bgcolor = "#FFFFFF", plot_bgcolor = "#FFFFFF",
    font = list(family = "Segoe UI, Arial, sans-serif", size = 13, color = "#243E59"),
    hoverlabel = list(bgcolor = "#08223D", bordercolor = "#08223D",
                      font = list(family = "Segoe UI, Arial, sans-serif", size = 13, color = "#FFFFFF"),
                      align = "left"),
    margin = list(l = margin[1], r = margin[2], t = margin[3], b = margin[4])
  ))
  widget <- plotly::as_widget(list(
    data = traces, layout = layout, source = id,
    shinyEvents = I(c("plotly_click", if (id == "day_scatter") "plotly_selected")),
    config = list(displayModeBar = FALSE, scrollZoom = FALSE, doubleClick = FALSE,
                  showTips = FALSE, displaylogo = FALSE)
  ))
  htmlwidgets::onRender(widget, "function(el, x) { window.bikeCharts.bind(el, x); }")
}

# Read only registered events, after the corresponding tab has rendered.
# Keyboard selections use the same handler and stable key as pointer selections.
on_chart_pick <- function(input, id, handler) {
  force(id)
  observeEvent(input[[paste0("plotly_click-", id)]], {
    event <- plotly::event_data("plotly_click", source = id, priority = "event")
    if (length(event$key)) handler(as.character(event$key[1]))
  })
  observeEvent(input[[paste0(id, "_inspect")]], {
    key <- input[[paste0(id, "_inspect")]]
    if (is.character(key) && length(key) == 1L) handler(key)
  })
}
