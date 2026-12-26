# Load the same staged files as the app without starting an HTTP server.
# Keep the dashboard theme separate from the PNG theme in the original tests.
library(shiny)
dashboard <- new.env()
app_dir <- file.path(project_dir, "app")
for (file in list.files(file.path(app_dir, "R"), pattern = "[.]R$", full.names = TRUE)) {
  sys.source(file, envir = dashboard)
}
raw_days <- read.csv(file.path(project_dir, "data/raw/day.csv"))
app_days <- dashboard$prepare_bike_data(read.csv(file.path(app_dir, "data/day.csv")))

# Compare column names, key order and every value, before display rounding.
plain_table <- function(data) {
  data <- as.data.frame(data)
  for (name in names(data)) {
    if (is.factor(data[[name]]) || inherits(data[[name]], "Date")) {
      data[[name]] <- as.character(data[[name]])
    }
  }
  rownames(data) <- NULL
  data
}
