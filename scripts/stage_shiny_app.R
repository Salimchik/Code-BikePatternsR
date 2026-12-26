# Run from the repository root before opening app/ or exporting it.
# Only these three files are generated. Edit the sources, never the copies.
stage_bike_app <- function(root = ".") {
  files <- c(
    "R/bike_analysis.R" = "R/bike_analysis.R",
    "R/bike_charts.R" = "R/bike_charts.R",
    "data/day.csv" = "data/raw/day.csv"
  )
  sources <- file.path(root, unname(files))
  targets <- file.path(root, "app", names(files))
  if (!all(file.exists(sources))) {
    stop("Missing source files. Run the staging script from the BikePatternsR root.")
  }
  for (dir in unique(dirname(targets))) {
    if (!dir.exists(dir)) dir.create(dir, recursive = TRUE)
  }
  expected <- unname(tools::md5sum(sources))
  if (anyNA(expected)) stop("Unable to read one of the source files.")
  current <- unname(tools::md5sum(targets))
  changed <- is.na(current) | current != expected
  for (i in which(changed)) {
    if (!file.copy(sources[i], targets[i], overwrite = TRUE)) {
      stop("Could not stage ", names(files)[i])
    }
  }
  if (!identical(unname(tools::md5sum(targets)), expected)) {
    stop("Staging failed. The app copies differ from the original files.")
  }
  message("BikePatternsR: verified 3 local files (", sum(changed), " updated).")
  invisible(targets)
}

stage_bike_app()
