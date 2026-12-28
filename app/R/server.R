# The data is prepared once. Each visitor gets independent filters and selections.
bike_server <- function(bike, cache_plots = grepl("wasm", R.version$platform)) {
  force(bike)
  function(input, output, session) {
    empty <- "No days match your filters. Adjust or reset filters."
    defaults <- list(year = "all", season = bike_plot_seasons,
                     weather = bike_weather_levels, day_type = "all")
    requested_filters <- reactiveVal(defaults)
    filter_state <- reactiveVal(defaults)
    comparison <- reactiveVal("Summer")
    selected_date <- reactiveVal(NULL)
    detail <- reactiveValues()

    # Update the four filters together. A NULL checkbox selection means none.
    observe({
      req(input$year, input$day_type)
      requested_filters(list(
        year = input$year, season = intersect(bike_plot_seasons, input$season),
        weather = intersect(bike_weather_levels, input$weather), day_type = input$day_type
      ))
    }, priority = 110)
    # Batch rapid edits before rebuilding tables and plots. Reset stays immediate.
    settled_filters <- debounce(requested_filters, function() {
      # Tables and their CSV download must reflect the latest selection immediately.
      if (isTRUE(input$tab %in% c("overview", "weather", "riders", "peaks"))) 120 else 0
    })
    observe({ filter_state(settled_filters()) }, priority = 20)
    filtered_data <- reactive({
      state <- filter_state()
      filter_bike_days(bike, state$year, state$season, state$weather, state$day_type)
    })
    plot_days <- reactive({
      data <- filtered_data()
      validate(need(nrow(data) > 0, empty))
      data
    })
    kpi_summary <- reactive(rental_kpis(filtered_data()))
    output$days <- renderText(bike_number(kpi_summary()$days))
    output$total <- renderText(bike_number(kpi_summary()$total))
    output$average <- renderText(bike_number(kpi_summary()$average, 2))
    output$share <- renderText({
      share <- kpi_summary()$share
      if (is.na(share)) "No data" else paste0(bike_number(share, 2), "%")
    })
    selection <- reactive({
      year <- filter_state()$year
      n <- kpi_summary()$days
      paste(if (year == "all") "2011\u20132012" else year, "\u00b7", n,
            if (n == 1) "day selected" else "days selected")
    })
    for (tab in c("overview", "weather", "riders", "peaks", "methods")) {
      output[[paste0("selection_", tab)]] <- renderText(selection())
    }

    # The extra season belongs only to chart 6. Drop choices with no matching day.
    comparison_options <- reactive(intersect(bike_plot_seasons, as.character(filtered_data()$season)))
    observeEvent(comparison_options(), {
      choices <- comparison_options()
      current <- comparison()
      if (!current %in% choices) {
        current <- if ("Summer" %in% choices) "Summer" else if (length(choices)) choices[1] else ""
        comparison(current)
      }
      updateSelectInput(session, "comparison_season", choices = choices, selected = current)
    }, priority = 10)
    observeEvent(input$comparison_season, {
      if (input$comparison_season %in% comparison_options()) comparison(input$comparison_season)
    })
    selected_comparison_season <- reactive({
      if (comparison() %in% comparison_options()) comparison() else ""
    })

    clear_details <- function() {
      selected_date(NULL)
      for (key in names(detail)) detail[[key]] <- NULL
    }
    observeEvent(filter_state(), clear_details(), priority = 9, ignoreInit = TRUE)
    observeEvent(input$chart_reset, {
      id <- input$chart_reset
      if (identical(id, "daily")) selected_date(NULL)
      if (id %in% names(detail)) detail[[id]] <- NULL
    })
    observeEvent(comparison(), { detail$by_weather <- NULL }, ignoreInit = TRUE)
    observeEvent(input$reset, {
      requested_filters(defaults)
      filter_state(defaults)
      comparison("Summer")
      updateRadioButtons(session, "year", selected = defaults$year)
      updateCheckboxGroupInput(session, "season", selected = defaults$season)
      updateCheckboxGroupInput(session, "weather", selected = defaults$weather)
      updateSelectInput(session, "day_type", selected = defaults$day_type)
      updateSelectInput(session, "comparison_season", choices = bike_plot_seasons, selected = "Summer")
      clear_details()
    }, ignoreInit = TRUE)

    # Reactive expressions remain lazy. A table shared between two tabs and its
    # CSV download is computed only once for a given selection.
    tables <- list(
      weather_summary = reactive(summarize_weather(filtered_data())),
      weather_group_summary = reactive(summarize_weather_groups(filtered_data())),
      season_weather_user_summary = reactive(summarize_season_weather_riders(filtered_data())),
      day_type_summary = reactive(summarize_day_types(filtered_data())),
      user_type_summary = reactive(summarize_riders(filtered_data())),
      season_summary = reactive(summarize_seasons(filtered_data())),
      season_day_type_comparison = reactive(compare_season_day_types(filtered_data())),
      top5_days = reactive(top_rental_days(filtered_data()))
    )
    selected_table <- reactive({
      req(input$summary_name %in% names(tables))
      tables[[input$summary_name]]()
    })
    show_table <- function(data, searchable = FALSE) {
      validate(need(nrow(data) > 0, empty))
      summary_widget(data, searchable)
    }
    output$weather_table <- DT::renderDT(show_table(tables$weather_summary()), server = FALSE)
    output$pooled_table <- DT::renderDT(show_table(tables$weather_group_summary()), server = FALSE)
    output$joint_table <- DT::renderDT(show_table(tables$season_weather_user_summary(), TRUE), server = FALSE)
    output$day_table <- DT::renderDT(show_table(tables$day_type_summary()), server = FALSE)
    output$rider_table <- DT::renderDT(show_table(tables$user_type_summary()), server = FALSE)
    output$top_table <- DT::renderDT(show_table(tables$top5_days()), server = FALSE)
    output$summary_table <- DT::renderDT(show_table(selected_table(), TRUE), server = FALSE)
    output$download <- downloadHandler(
      filename = function() {
        req(input$summary_name %in% names(tables))
        paste0(input$summary_name, ".csv")
      },
      contentType = "text/csv", content = function(file) write_bike_csv(selected_table(), file)
    )

    # Shiny supplies the actual plot width, including after opening a full screen card.
    plot_width <- function(id) {
      width <- session$clientData[[paste0("output_", id, "_width")]]
      if (is.null(width) || width <= 0) 900 else width
    }
    panel_columns <- function(id) if (plot_width(id) < 730) 1L else 2L
    # Only the layout changes at a breakpoint. Plotly handles pixel-level resizing.
    chart_width <- function(id) {
      width <- plot_width(id)
      if (width < 490) 360L else if (width < 730) 600L else if (width < 900) 800L else 1000L
    }

    # Session-local caches hold only widgets that use global filters. A change
    # of layout can also change the number of panels per row and axis labels.
    cache_widget <- function(widget, id) {
      force(id)
      if (!cache_plots) return(widget)
      bindCache(widget, filter_state(), bike, chart_width(id), cache = "session")
    }

    # Weather and seasons. The counts come from the same plot data that is drawn.
    counts_plot <- reactive(plot_days_by_season_weather(filtered_data(), FALSE))
    weather_counts <- reactive(counts_plot()$data)
    output$sample_note <- renderText({
      n <- tables$weather_summary()$days
      if (!sum(n)) return(empty)
      paste0("Days by weather: ", n[1], " clear, ", n[2], " mist or cloudy, ",
             n[3], " light rain or snow, ", n[4], " heavy rain or snow. Zero means no matching days.")
    })
    output$counts <- plotly::renderPlotly({
      plot_days()
      counts_widget(weather_counts(), chart_width("counts"))
    })
    weather_plot <- reactive({
      season <- selected_comparison_season()
      validate(need(nzchar(season), empty))
      plot_rentals_by_weather(plot_days(), season, FALSE, panel_columns("by_weather"))
    })
    output$by_weather <- plotly::renderPlotly({
      weather_widget(weather_plot(), chart_width("by_weather"))
    })
    on_chart_pick(input, "counts", function(season) {
      if (!season %in% bike_plot_seasons) return()
      counts <- weather_counts()
      n <- counts$days[counts$season == season]
      total <- sum(n)
      if (total == 0L) {
        detail$counts <- paste0(season, " \u00b7 0 days. The comparison below is unchanged.")
        return()
      }
      detail$counts <- paste0(season, " \u00b7 ", total, if (total == 1L) " day" else " days",
                              " \u00b7 ", paste(bike_weather_levels, n, sep = " ", collapse = " \u00b7 "))
      comparison(season)
      updateSelectInput(session, "comparison_season", selected = season)
    })
    on_chart_pick(input, "by_weather", function(key) {
      data <- weather_plot()$data
      hit <- data[paste(data$dteday, data$user_type, sep = "|") == key, ]
      if (nrow(hit) != 1L) return()
      detail$by_weather <- paste(format(hit$dteday), hit$user_type, hit$weather,
                                 paste(bike_number(hit$rentals), "rentals"), sep = " \u00b7 ")
    })

    # Pin a real date, even if several days are plotted within a few pixels.
    output$daily <- plotly::renderPlotly({
      daily_widget(plot_daily_rentals(plot_days(), FALSE), chart_width("daily"))
    }) |> cache_widget("daily")
    on_chart_pick(input, "daily", function(key) {
      days <- filtered_data()$dteday
      index <- match(key, as.character(days))
      if (!is.na(index)) selected_date(days[index])
    })
    move_day <- function(step) {
      days <- filtered_data()$dteday
      if (!length(days)) return()
      position <- match(selected_date(), days)
      if (!length(position) || is.na(position)) {
        position <- if (step > 0) 0L else length(days) + 1L
      }
      selected_date(days[max(1, min(length(days), position + step))])
    }
    observeEvent(input$previous_day, move_day(-1))
    observeEvent(input$next_day, move_day(1))
    # Navigation follows the selected dates, even if a filter leaves gaps.
    # With no pinned date either end of a multi-day selection is available.
    observe({
      days <- filtered_data()$dteday
      n <- length(days)
      date <- selected_date()
      updateActionButton(session, "previous_day", disabled = n < 2L || identical(date, days[1L]))
      updateActionButton(session, "next_day", disabled = n < 2L || identical(date, days[n]))
    })
    output$daily_detail <- renderText({
      data <- filtered_data()
      if (!nrow(data)) return("Use Reset filters to restore all days.")
      if (nrow(data) == 1L) return(day_details(data))
      date <- selected_date()
      day_details(data[data$dteday %in% date, ])
    })
    monthly_plot <- reactive({
      plot_monthly_rentals_by_year(plot_days(), FALSE, panel_columns("monthly"))
    })
    output$monthly <- plotly::renderPlotly({
      monthly_widget(monthly_plot(), chart_width("monthly"))
    }) |> cache_widget("monthly")
    output$monthly_note <- renderText({
      years <- sort(unique(format(filtered_data()$dteday, "%Y")))
      if (!length(years)) return("Monthly averages use the days in the current selection.")
      paste("Average daily rentals by rider type in", paste(years, collapse = " and "))
    })
    on_chart_pick(input, "monthly", function(key) {
      parts <- strsplit(key, "|", fixed = TRUE)[[1]]
      data <- monthly_plot()$data
      if (length(parts) != 2 || !parts[1] %in% as.character(1:12) ||
          !parts[2] %in% levels(data$user_type)) return()
      m <- as.integer(parts[1])
      rows <- data[data$month == m & data$user_type == parts[2] & !is.na(data$days), ]
      detail$monthly <- if (nrow(rows)) {
        groups <- paste0(rows$year, "  ", vapply(rows$average_rentals, bike_number, "", digits = 2),
                         " (n = ", rows$days, ")")
        paste(c(month.abb[m], parts[2], groups), collapse = " \u00b7 ")
      } else "No matching days in this month."
    })

    # Rider patterns: both axes on chart 5 describe the same calendar day.
    weekday_plot <- reactive(plot_rentals_by_weekday(plot_days(), FALSE))
    output$weekday <- plotly::renderPlotly({
      weekday_widget(weekday_plot(), chart_width("weekday"))
    })
    on_chart_pick(input, "weekday", function(key) {
      data <- weekday_plot()$data
      rows <- data[data$weekday == key, ]
      if (!nrow(rows)) return()
      detail$weekday <- paste(
        c(as.character(rows$weekday[1]), paste("n =", rows$days[1]),
          paste(rows$user_type, vapply(rows$average_rentals, bike_number, "", digits = 2))),
        collapse = " \u00b7 "
      )
    })
    output$day_scatter <- plotly::renderPlotly({
      plot <- plot_rentals_by_day_type(plot_days(), FALSE)
      scatter_widget(plot, chart_width("day_scatter"))
    })
    # Intersect with the current selection so a stale event cannot reintroduce
    # filtered days. A date is counted at most once, even in a multi-selection.
    picked_days <- function(keys) {
      days <- filtered_data()
      days[as.character(days$dteday) %in% keys, , drop = FALSE]
    }
    on_chart_pick(input, "day_scatter", function(key) {
      selected <- picked_days(key)
      if (nrow(selected) == 1L) detail$day_scatter <- day_details(selected)
    })
    observeEvent(input[["plotly_selected-day_scatter"]], {
      event <- plotly::event_data("plotly_selected", source = "day_scatter", priority = "event")
      selected <- picked_days(event$key)
      detail$day_scatter <- if (nrow(selected) == 1L) {
        day_details(selected)
      } else if (nrow(selected) > 1L) {
        paste(nrow(selected), "days selected \u00b7 Mean rentals per day",
              bike_number(average_rentals(selected$cnt), 2))
      } else "No points inside this selection."
    })

    # Peaks: keep the original observation key when matching a click in a facet.
    temperature_plot <- reactive(plot_rentals_by_temperature(plot_days(), FALSE))
    output$temperature <- plotly::renderPlotly({
      temperature_widget(temperature_plot(), chart_width("temperature"))
    }) |> cache_widget("temperature")
    on_chart_pick(input, "temperature", function(key) {
      day <- picked_days(key)
      if (nrow(day) == 1L) {
        detail$temperature <- paste(day_details(day), "\u00b7 Temperature", bike_number(day$temp, 3))
      }
    })
    output$top <- plotly::renderPlotly({
      top <- tables$top5_days()
      validate(need(nrow(top) > 0, empty))
      top_widget(plot_top_rental_days(top, FALSE), chart_width("top"))
    }) |> cache_widget("top")
    on_chart_pick(input, "top", function(key) {
      top <- tables$top5_days()
      index <- match(key, as.character(top$dteday))
      if (!is.na(index)) detail$top <- day_details(top[index, ])
    })

    hints <- c(
      counts = "Select a season on the chart to compare rider types below.",
      by_weather = "Select a point to highlight the same date for both rider types.",
      monthly = "Select a month to compare daily averages in each year.",
      weekday = "Select a weekday to see the two averages and the number of days.",
      day_scatter = "Select a day, or use Box or Lasso to compare several days.",
      temperature = "Select a point to see its date and rental counts.",
      top = "Select a bar to see that day in detail."
    )
    for (chart in names(hints)) {
      local({
        id <- chart
        output[[paste0(id, "_detail")]] <- renderText({
          if (!nrow(filtered_data())) return("Use Reset filters to restore all days.")
          if (is.null(detail[[id]])) hints[[id]] else detail[[id]]
        })
      })
    }
  }
}
