# The sidebar controls the common selection on all five pages.
# These inline line icons work without an icon font or a network request.
bike_icon <- function(name, size = 20) {
  path <- switch(name,
    zoom = '<circle cx="10" cy="10" r="7"/><path d="M15 15l6 6M7 10h6m-3-3v6"/>',
    pan = '<path d="M3 12h18M12 3v18M6 9l-3 3 3 3m12-6 3 3-3 3M9 6l3-3 3 3M9 18l3 3 3-3"/>',
    select = '<rect x="3" y="4" width="18" height="16" stroke-dasharray="3 3" rx="2"/>',
    lasso = '<path d="M9 18c-4-1-7-3-7-7 0-5 5-8 11-8 5 0 9 3 9 7 0 5-5 7-9 7m-2 2c1 2 4 3 7 2"/><circle cx="11" cy="17" r="2"/>',
    bike = '<circle cx="5" cy="16" r="4"/><circle cx="19" cy="16" r="4"/><path d="M5 16l5-8h6l-5 8H5m6 0L8 5H5m14 11L15 4h3"/>',
    filters = '<path d="M3 6h4m4 0h10M3 12h10m4 0h4M3 18h4m4 0h10"/><circle cx="9" cy="6" r="2"/><circle cx="15" cy="12" r="2"/><circle cx="9" cy="18" r="2"/>',
    calendar = '<rect x="3" y="5" width="18" height="16" rx="3"/><path d="M7 3v4m10-4v4M3 10h18M7 14h2m4 0h2m-8 3h2"/>',
    reset = '<path d="M3 11a9 9 0 1 1 2.5 7M3 4v7h7"/>',
    avg = '<path d="M3 20h18M5 16v-4m6 4V8m6 8V5M3 8l7-5"/>',
    people = '<circle cx="9" cy="8" r="3.5"/><path d="M2 20v-1a6 6 0 0 1 6-6h2a6 6 0 0 1 6 6v1m0-15a3.5 3.5 0 0 1 0 6m2 3a5 5 0 0 1 4 5v1"/>',
    chart = '<path d="M3 4v16h18M6 14l4-5 4 3 6-7"/>',
    cursor = '<path d="M5 3l14 9-6 1-3 6zM14 15l4 5"/>',
    info = '<circle cx="12" cy="12" r="9"/><path d="M12 11v5m0-9v.5"/>',
    download = '<path d="M12 3v12m-5-5 5 5 5-5M4 16v4h16v-4"/>'
  )
  HTML(sprintf('<svg aria-hidden="true" focusable="false" width="%d" height="%d" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">%s</svg>', size, size, path))
}

bike_sidebar <- function(seasons, weather) {
  bslib::sidebar(
    id = "filters", width = 266, open = "desktop", resizable = FALSE,
    bg = "#FFFFFF", fg = "#243E59", padding = "20px", gap = "0px",
    div(class = "filter-heading", bike_icon("filters"), tags$h2("Filters")),
    radioButtons("year", "Year", c("Both years" = "all", "2011", "2012"),
                 selected = "all", inline = TRUE),
    checkboxGroupInput("season", "Season", seasons, selected = seasons),
    checkboxGroupInput("weather", "Weather", weather, selected = weather),
    selectInput("day_type", "Day type", c("All days" = "all", "Working day",
                "Weekend or holiday"), selectize = FALSE),
    actionButton("reset", tagList(bike_icon("reset", 17), "Reset filters"),
                 class = "btn-primary reset-button"),
    div(class = "source-note", tags$strong("Data source"),
        tags$a("UCI Bike Sharing Dataset",
               href = "https://archive.ics.uci.edu/dataset/275/bike+sharing+dataset",
               target = "_blank", rel = "noopener noreferrer"),
        span("Capital Bikeshare \u00b7 2011\u20132012"))
  )
}

metric_box <- function(title, id, icon) {
  bslib::value_box(
    title = tagList(span(class = "metric-icon", bike_icon(icon, 19)), title),
    value = textOutput(id, inline = TRUE), fill = FALSE, class = paste("metric", id)
  )
}

# plotlyOutput includes the widget tag and dependency metadata. Add focus and
# screen reader attributes to the actual element, keeping both parts together.
chart_output <- function(id, title) {
  result <- plotly::plotlyOutput(id, height = "100%", reportTheme = FALSE)
  result[[1]] <- htmltools::tagAppendAttributes(
    result[[1]], tabindex = "0", role = "group", `aria-label` = title,
    `aria-describedby` = paste("chart_keys", paste0(id, "_detail"))
  )
  result
}

chart_card <- function(id, title, caption, tools = NULL, class = "", series = NULL,
                       modes = NULL, focus = FALSE) {
  bslib::card(
    full_screen = TRUE, fill = FALSE, class = paste("chart-card", class),
    bslib::card_header(
      div(tags$h2(title), tags$p(caption)), tools
    ),
    bslib::card_body(
      fill = FALSE, padding = "0", chart_controls(id, title, series, modes, focus)
    ),
    bslib::card_body(
      class = "plot-wrap", padding = "0", fillable = TRUE,
      chart_output(id, title),
      span(class = "chart-progress", role = "status", "Updating chart\u2026")
    ),
    bslib::card_footer(
      div(class = "detail-row", bike_icon("cursor", 18),
          div(role = "status", textOutput(paste0(id, "_detail"), inline = TRUE)),
          if (id == "daily") div(class = "step-day",
            actionButton("previous_day", "Previous", title = "Previous selected date"),
            actionButton("next_day", "Next", title = "Next selected date")
          ))
    )
  )
}

table_card <- function(id, title, note = NULL) {
  bslib::card(
    full_screen = TRUE, fill = FALSE, class = "table-card",
    bslib::card_header(div(tags$h2(title), if (!is.null(note)) tags$p(note))),
    bslib::card_body(div(class = "table-wrap", DT::DTOutput(id)))
  )
}

page_intro <- function(id, title, subtitle) {
  div(class = "intro",
      div(tags$h1(title), tags$p(subtitle)),
      div(class = "selection", bike_icon("calendar", 17),
          textOutput(paste0("selection_", id), inline = TRUE)))
}

bike_ui <- function() {
  seasons <- bike_plot_seasons
  weather <- bike_weather_levels
  in_browser <- grepl("wasm", R.version$platform)
  # Register DataTables once, before several hidden tables can become visible
  # in the same update. In webR they can otherwise race to load the core script.
  table_assets <- DT::datatable(data.frame(days = integer()))$dependencies
  tag <- function(...) div(class = "page-content", ...)
  bslib::page_navbar(
    title = div(class = "brand", bike_icon("bike", 34),
                span(HTML("BikePatterns<strong>R</strong>"))),
    window_title = "BikePatternsR",
    lang = "en", id = "tab", fillable = FALSE,
    navbar_options = bslib::navbar_options(theme = "dark", bg = "#08223D"),
    theme = dashboard_theme(),
    header = tags$head(
      table_assets,
      plotly::as_widget(list())$dependencies,
      tags$link(rel = "stylesheet", href = "styles.css"),
      tags$link(rel = "icon", href = "data:,"),
      tags$script(src = "navigation.js", defer = NA),
      tags$script(src = "charts.js", defer = NA),
      if (in_browser) tags$script(src = "download.js", defer = NA)
    ),
    sidebar = bike_sidebar(seasons, weather),
    footer = span(id = "chart_keys", class = "visually-hidden",
                  "Use left and right arrows to explore points, Home or End to jump and Enter to show details."),
    bslib::nav_panel("Overview", value = "overview", tag(
      page_intro("overview", "Rental overview",
                 "How do daily bicycle rentals vary across different conditions?"),
      bslib::layout_columns(
        class = "metrics", fill = FALSE, gap = "16px",
        col_widths = bslib::breakpoints(xs = 6, sm = 6, md = 6, lg = 3),
        metric_box("Days analysed", "days", "calendar"),
        metric_box("Total rentals", "total", "bike"),
        metric_box("Average rentals/day", "average", "avg"),
        metric_box("Registered share", "share", "people")
      ),
      chart_card("daily", "Daily rentals over time",
                 "Total rentals per day. Select a date for the rider breakdown.",
                 modes = c(Zoom = "zoom", Pan = "pan")),
      chart_card("monthly", "Monthly bike rentals by year",
                 textOutput("monthly_note", inline = TRUE),
                 class = "paired", series = year_colours)
    )),
    bslib::nav_panel("Weather & Seasons", value = "weather", tag(
      page_intro("weather", "Weather & seasons",
                 "Check how many days support each comparison before comparing rentals."),
      chart_card("counts", "Days by season and weather",
                 textOutput("sample_note", inline = TRUE),
                 series = bike_weather_colors, focus = TRUE, class = "weather-counts"),
      chart_card("by_weather", "Daily rentals by weather",
                 "Each dot represents one day for the selected season. Both panels use the same scale.",
                 tools = selectInput("comparison_season", "Season for comparison",
                                     seasons, "Summer", selectize = FALSE), class = "paired"),
      table_card("weather_table", "Weather summary",
                 "Small groups can be sensitive to a single unusual day. Variance measures day-to-day spread."),
      table_card("pooled_table", "Clear vs other weather"),
      table_card("joint_table", "Season, weather and rider type",
                 "Both rider types refer to the same days. Avoid adding their day counts. This table uses all global filters.")
    )),
    bslib::nav_panel("Rider Patterns", value = "riders", tag(
      page_intro("riders", "Rider patterns",
                 "Compare casual and registered rentals across the week."),
      chart_card("weekday", "Average rentals by weekday",
                 "Counts below each weekday show the number of days. Select a rider type to show or hide it.",
                 series = rider_colours),
      chart_card("day_scatter", "Daily rentals by day type",
                 "Each point pairs the casual and registered rentals on one day.",
                 class = "paired",
                 modes = c(Box = "select", Lasso = "lasso", Zoom = "zoom", Pan = "pan")),
      div(class = "two-tables",
          table_card("day_table", "Day type comparison"),
          table_card("rider_table", "Rentals by rider type"))
    )),
    bslib::nav_panel("Temperature & Peaks", value = "peaks", tag(
      page_intro("peaks", "Temperature & peaks",
                 "Compare temperatures across seasons and explore the busiest days."),
      chart_card("temperature", "Temperature and daily rentals",
                 "Temperature is normalised from 0 to 1. Each row has its own rental scale.",
                 class = "temperature-grid", series = bike_weather_colors,
                 modes = c(Zoom = "zoom", Pan = "pan")),
      chart_card("top", "Busiest rental days",
                 "Up to five days, ranked by total rentals. Earlier dates come first in a tie.",
                 series = rider_colours, focus = TRUE),
      table_card("top_table", "Top days in detail")
    )),
    bslib::nav_panel("Data & Methods", value = "methods", tag(
      page_intro("methods", "Data & methods",
                 "Capital Bikeshare in Washington, DC. The source covers 731 days from 1 Jan 2011 to 31 Dec 2012."),
      bslib::card(
        fill = FALSE, full_screen = TRUE, class = "table-card",
        bslib::card_header(
          selectInput("summary_name", "Summary table", summary_choices, selectize = FALSE,
                      width = "100%"),
          downloadButton("download", "Download CSV", icon = NULL,
                         class = if (in_browser) "btn-primary wasm-csv" else "btn-primary")
        ),
        bslib::card_body(
          tags$p(class = "download-note", "CSV includes the full summary for the selected filters. Table search and sorting only change this view."),
          div(class = "table-wrap", DT::DTOutput("summary_table"))
        )
      ),
      bslib::accordion(
        id = "methods_details", open = "source",
        bslib::accordion_panel("Dataset and definitions", value = "source",
          tags$p("One row represents one day of rentals. A rider can take more than one trip."),
          tags$p("The total (cnt) combines casual and registered rentals. Working days exclude weekends and public holidays. Seasons and weather follow the daily dataset categories."),
          tags$a("UCI Bike Sharing Dataset", href = "https://archive.ics.uci.edu/dataset/275/bike+sharing+dataset", target = "_blank", rel = "noopener noreferrer")
        ),
        bslib::accordion_panel("How the measures work",
          tags$p("The mean divides total rentals by the number of observed days. The median is the middle daily value. Sample variance uses n \u2212 1 and needs at least two observations."),
          tags$p("Registered share is the percentage of all rentals made by registered riders. No data means the measure is unavailable.")
        ),
        bslib::accordion_panel("Limits of the analysis",
          tags$p("Weather groups differ in size. The full dataset has 463 clear days and 21 days with light rain or snow. No days have heavy rain or snow."),
          tags$p("These historical comparisons describe associations. They cannot establish that the weather caused a change in demand.")
        )
      )
    ))
  )
}
