# The data is prepared once. Each visitor gets independent filters and selections.
bike_server <- function(bike, cache_plots = grepl("wasm", R.version$platform)) {
  force(bike)
  function(input, output, session) {
    empty <- "No days match your filters. Adjust or reset filters."
    defaults <- list(year = "all", season = bike_plot_seasons,
                     weather = bike_weather_levels, day_type = "all")
    filter_state <- reactiveVal(defaults)
    comparison <- reactiveVal("Summer")
    selected_date <- reactiveVal(NULL)
    detail <- reactiveValues()

    # Update the four filters together. A NULL checkbox selection means none.
    observe({
      req(input$year, input$day_type)
      filter_state(list(
        year = input$year, season = intersect(bike_plot_seasons, input$season),
        weather = intersect(bike_weather_levels, input$weather), day_type = input$day_type
      ))
    }, priority = 20)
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
      session$resetBrush("rider_brush")
    }
    observeEvent(filter_state(), clear_details(), priority = 9, ignoreInit = TRUE)
    observeEvent(comparison(), { detail$by_weather <- NULL }, ignoreInit = TRUE)
    observeEvent(input$reset, {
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

    # webR is slower at drawing dense charts. Reuse an image only within this
    # session for the same daily data, filters, pixel ratio and exact dimensions.
    # These four plots do not depend on the local weather comparison.
    cache_browser_plot <- function(plot) {
      if (!cache_plots) return(plot)
      bindCache(plot, filter_state(), bike, cache = "session", sizePolicy = identity)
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
    output$counts <- renderPlot({
      plot_days()
      width <- plot_width("counts")
      weather_count_plot(counts_plot(), width)
    }, res = 96, alt = "Day counts by season and weather. Each bar is labelled with its sample size.")
    weather_plot <- reactive({
      season <- selected_comparison_season()
      validate(need(nzchar(season), empty))
      plot_rentals_by_weather(plot_days(), season, FALSE, panel_columns("by_weather"))
    })
    output$by_weather <- renderPlot({
      card_plot(weather_plot(), plot_width("by_weather"))
    }, res = 96, alt = "Casual and registered daily rentals by weather, using a common scale.")
    observeEvent(input$counts_click, {
      i <- round(input$counts_click$x)
      if (!i %in% seq_along(bike_plot_seasons)) return()
      season <- bike_plot_seasons[i]
      counts <- weather_counts()
      n <- counts$days[counts$season == season]
      detail$counts <- paste0(season, " \u00b7 ", sum(n), " days \u00b7 ",
                              paste(bike_weather_levels, n, sep = " ", collapse = " \u00b7 "))
      if (season %in% comparison_options()) {
        comparison(season)
        updateSelectInput(session, "comparison_season", selected = season)
      }
    })
    weather_points <- reactive({
      # Reuse the seeded jitter coordinates instead of guessing where dots were drawn.
      plot <- weather_plot()
      points <- plot$data
      points$x_position <- as.numeric(ggplot2::layer_data(plot)$x)
      points
    })
    observeEvent(input$by_weather_click, {
      # The dots already have numeric x positions. Do not match them to text labels.
      click <- input$by_weather_click
      click$domain$discrete_limits$x <- NULL
      hit <- nearPoints(weather_points(), click, xvar = "x_position", yvar = "rentals",
                        threshold = 22, maxpoints = 1)
      detail$by_weather <- if (nrow(hit)) paste(format(hit$dteday), hit$user_type, hit$weather,
        paste(bike_number(hit$rentals), "rentals"), sep = " \u00b7 ") else NULL
    })

    # Overview: a click pins the closest selected date. Hovering is temporary.
    output$daily <- renderPlot({
      daily_card_plot(plot_daily_rentals(plot_days(), FALSE), plot_width("daily"))
    }, res = 96, alt = "Daily rental counts in date order. Use Previous or Next to inspect individual dates.") |>
      cache_browser_plot()
    day_at <- function(position) {
      data <- filtered_data()
      days <- data$dteday
      if (is.null(position$x) || !length(days)) return(NULL)
      # On small screens many dates share a pixel. At a peak use both axes,
      # otherwise let the user follow dates along the horizontal axis.
      if (!is.null(position$coords_css)) {
        hit <- nearPoints(data, position, xvar = "dteday", yvar = "cnt",
                          threshold = 8, maxpoints = 1)
        if (nrow(hit)) return(hit$dteday[1])
      }
      days[which.min(abs(as.numeric(days) - position$x))]
    }
    observeEvent(input$daily_click, selected_date(day_at(input$daily_click)))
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
    observeEvent(input$daily_hover, {
      detail$hover <- day_at(input$daily_hover)
    }, ignoreNULL = FALSE)
    output$daily_detail <- renderText({
      data <- filtered_data()
      if (!nrow(data)) return("Use Reset filters to restore all days.")
      date <- selected_date()
      if (is.null(date)) date <- detail$hover
      day_details(data[data$dteday %in% date, ])
    })
    monthly_plot <- reactive({
      plot_monthly_rentals_by_year(plot_days(), FALSE, panel_columns("monthly"))
    })
    output$monthly <- renderPlot({
      monthly_card_plot(monthly_plot(), plot_width("monthly"))
    }, res = 96, alt = "Average daily casual and registered rentals by month and year.") |>
      cache_browser_plot()
    output$monthly_note <- renderText({
      years <- sort(unique(format(filtered_data()$dteday, "%Y")))
      if (!length(years)) return("Monthly averages use the days in the current selection.")
      paste("Average daily rentals by rider type in", paste(years, collapse = " and "))
    })
    observeEvent(input$monthly_click, {
      point <- input$monthly_click
      data <- monthly_plot()$data
      m <- round(point$x)
      rows <- data[data$month == m & data$user_type == point$panelvar1 & !is.na(data$days), ]
      detail$monthly <- if (nrow(rows)) {
        groups <- paste0(rows$year, "  ", vapply(rows$average_rentals, bike_number, "", digits = 2),
                         " (n = ", rows$days, ")")
        paste(c(month.abb[m], point$panelvar1, groups), collapse = " \u00b7 ")
      } else "No matching days in this month."
    })

    # Rider patterns: both axes on chart 5 describe the same calendar day.
    weekday_plot <- reactive(plot_rentals_by_weekday(plot_days(), FALSE))
    output$weekday <- renderPlot({
      weekday_card_plot(weekday_plot(), plot_width("weekday"))
    }, res = 96, alt = "Mean daily rentals per weekday for casual and registered riders, with day counts.")
    observeEvent(input$weekday_click, {
      data <- weekday_plot()$data
      rows <- data[as.integer(data$weekday) == round(input$weekday_click$x), ]
      if (!nrow(rows)) return()
      detail$weekday <- paste(
        c(as.character(rows$weekday[1]), paste("n =", rows$days[1]),
          paste(rows$user_type, vapply(rows$average_rentals, bike_number, "", digits = 2))),
        collapse = " \u00b7 "
      )
    })
    output$day_scatter <- renderPlot({
      plot <- plot_rentals_by_day_type(plot_days(), FALSE, panel_columns("day_scatter"))
      card_plot(plot, plot_width("day_scatter"))
    }, res = 96, alt = "Each point pairs the same day's casual and registered rentals by day type.")
    observeEvent(input$day_scatter_click, {
      selected <- nearPoints(filtered_data(), input$day_scatter_click, xvar = "casual",
                             yvar = "registered", maxpoints = 1, threshold = 22)
      detail$day_scatter <- if (nrow(selected)) day_details(selected) else NULL
    })
    observeEvent(input$rider_brush, {
      selected <- brushedPoints(filtered_data(), input$rider_brush, xvar = "casual", yvar = "registered")
      detail$day_scatter <- if (nrow(selected) == 1) {
        day_details(selected)
      } else if (nrow(selected) > 1) {
        paste(nrow(selected), "days in the box \u00b7 Mean rentals per day",
              bike_number(average_rentals(selected$cnt), 2))
      } else "No points inside this selection."
    })

    # Peaks: keep the original observation key when matching a click in a facet.
    temperature_plot <- reactive(plot_rentals_by_temperature(plot_days(), FALSE))
    output$temperature <- renderPlot({
      temperature_card_plot(temperature_plot(), plot_width("temperature"))
    }, res = 96, alt = "Normalised temperature and daily rentals for each season and rider type.") |>
      cache_browser_plot()
    observeEvent(input$temperature_click, {
      hit <- nearPoints(temperature_plot()$data, input$temperature_click, xvar = "temp",
                        yvar = "rentals", maxpoints = 1, threshold = 22)
      data <- filtered_data()
      detail$temperature <- if (nrow(hit)) paste(
        day_details(data[data$dteday == hit$dteday, ]), " \u00b7 Temperature", bike_number(hit$temp, 3)
      ) else NULL
    })
    output$top <- renderPlot({
      top <- tables$top5_days()
      validate(need(nrow(top) > 0, empty))
      top_card_plot(plot_top_rental_days(top, FALSE), plot_width("top"))
    }, res = 96, alt = "Highest daily totals with their casual and registered components.") |>
      cache_browser_plot()
    observeEvent(input$top_click, {
      top <- tables$top5_days()
      index <- nrow(top) + 1L - round(input$top_click$y)
      if (index %in% seq_len(nrow(top))) detail$top <- day_details(top[index, ])
    })

    hints <- c(
      counts = "Select a season on the chart to compare rider types below.",
      by_weather = "Select a point for the rider type, weather and rental count.",
      monthly = "Select a month to compare daily averages in each year.",
      weekday = "Select a weekday to see the two averages and the number of days.",
      day_scatter = "Select a day or drag across a cluster to inspect several days.",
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
