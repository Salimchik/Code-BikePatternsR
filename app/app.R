# Start with shiny::runApp("app") after staging from the project root.
# Shiny automatically loads the definitions in this directory's R/ folder.
library(shiny)

if (!file.exists("data/day.csv") || !exists("prepare_bike_data") ||
    !exists("plot_daily_rentals")) {
  stop("App assets are missing. Run scripts/stage_shiny_app.R in the project root.")
}

# Read and prepare the daily records once, outside the per-session server.
bike_days <- prepare_bike_data(read.csv("data/day.csv"))
shinyApp(ui = bike_ui(), server = bike_server(bike_days))
