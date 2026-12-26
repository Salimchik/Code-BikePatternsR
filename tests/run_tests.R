# Run from the BikePatternsR project root: Rscript tests/run_tests.R
if (!requireNamespace("testthat", quietly = TRUE)) {
  stop("Install testthat first: install.packages('testthat')", call. = FALSE)
}

# Load the functions without running the scripts that produce CSVs and PNGs.
if (!all(file.exists(c("app/R/bike_analysis.R", "app/R/bike_charts.R", "app/data/day.csv")))) {
  source("scripts/stage_shiny_app.R", local = TRUE)
}
bike_test_env <- new.env()
bike_test_env$project_dir <- getwd()
sys.source("R/functions.R", envir = bike_test_env)
sys.source("R/plot_functions.R", envir = bike_test_env)

testthat::test_dir("tests/testthat", env = bike_test_env, reporter = "summary")
