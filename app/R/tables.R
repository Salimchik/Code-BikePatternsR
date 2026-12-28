# Preserve numeric types for sorting. Only the displayed cells are formatted.
summary_widget <- function(data, searchable = FALSE) {
  labels <- c(
    dteday = "Date", season = "Season", weather = "Weather", weather_group = "Weather group",
    day_type = "Day type", user_type = "Rider type", days = "Days", average = "Mean",
    median = "Median", variance = "Sample variance", casual = "Casual",
    registered = "Registered", cnt = "Total", "Working day" = "Working day",
    "Weekend or holiday" = "Weekend or holiday"
  )
  if ("dteday" %in% names(data)) data$dteday <- format(data$dteday, "%Y-%m-%d")
  numbers <- vapply(data, is.numeric, logical(1))
  averages <- names(data) %in% c("average", "median", "variance", "Working day", "Weekend or holiday")

  # DataTables uses zero-based column numbers. Preserve CSV order on first load.
  columns <- lapply(seq_along(data), function(i) {
    column <- list(targets = i - 1L, className = if (numbers[i]) "right" else "left")
    if (numbers[i]) {
      digits <- if (averages[i]) 2 else 0
      column$render <- DT::JS(sprintf(
        "function(value, type) {
          if (type !== 'display') return value;
          if (value === null) return 'No data';
          return Number(value).toLocaleString('en-US', {
            minimumFractionDigits: %d, maximumFractionDigits: %d
          });
        }", digits, digits
      ))
      column$defaultContent <- "No data"
    }
    column
  })
  paged <- nrow(data) > 8
  DT::datatable(
    data, rownames = FALSE, colnames = unname(labels[names(data)]),
    class = "compact hover", selection = "none", escape = TRUE,
    options = list(
      # Only the grid can pan horizontally. Search and paging stay in view.
      dom = paste0(if (searchable) "f" else "", '<"table-scroll"t>', if (paged) "ip" else ""),
      searching = searchable, paging = paged, pageLength = 8, autoWidth = FALSE,
      columnDefs = columns, order = list(),
      language = list(search = "Search", zeroRecords = "No rows match this search.")
    )
  )
}
