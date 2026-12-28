# Run from the repository root with Rscript --vanilla scripts/export_shinylive.R.
# The build stays local. Only the files explicitly listed below enter app.json.
build_bike_site <- function() {
  # Optional local build tools stay separate from the dashboard's dependencies.
  if (dir.exists("build/r-library")) {
    original_libs <- .libPaths()
    .libPaths(c("build/r-library", original_libs))
    on.exit(.libPaths(original_libs), add = TRUE)
  }
  if (!requireNamespace("shinylive", quietly = TRUE)) {
    stop("Install the build dependencies listed in README.md before exporting.")
  }
  source("scripts/stage_shiny_app.R", local = TRUE)
  files <- readLines("scripts/app_files.txt")
  source_files <- file.path("app", files)
  stopifnot(!anyDuplicated(files), all(file.exists(source_files)))
  bundle <- tempfile("bike-app-")
  dir.create(bundle)
  for (dir in c("R", "data", "www")) dir.create(file.path(bundle, dir))
  if (!all(file.copy(source_files, file.path(bundle, files)))) {
    stop("Could not assemble the standalone application.")
  }

  # Keep a reusable cache for repeat exports in the generated site folder.
  site <- "build/site"
  old <- options("timeout", "repos")
  on.exit(options(old), add = TRUE)
  options(timeout = max(300, getOption("timeout")))
  if (identical(unname(getOption("repos")["CRAN"]), "@CRAN@")) {
    repos <- getOption("repos")
    repos["CRAN"] <- "https://cloud.r-project.org"
    options(repos = repos)
  }
  shinylive::export(
    bundle, site, wasm_packages = TRUE, assets_version = "0.11.2",
    template_params = list(
      title = "BikePatternsR",
      include_in_head = paste(
        '<link rel="icon" href="data:,">', "<style>",
        paste(readLines("scripts/shinylive.css", warn = FALSE), collapse = "\n"),
        "</style>", sep = "\n"
      )
    )
  )

  # Confirm the browser can find its runtime, data and every downloaded binary.
  required <- c("index.html", "app.json", "shinylive-sw.js",
                "shinylive/shinylive.js", "shinylive/load-shinylive-sw.js",
                "shinylive/webr/R.wasm", "shinylive/webr/packages/metadata.rds")
  if (!all(file.exists(file.path(site, required)))) stop("Incomplete Shinylive site.")
  manifest <- jsonlite::read_json(file.path(site, "app.json"))
  exported <- vapply(manifest, function(item) item$name, character(1))
  if (!setequal(files, exported) || anyDuplicated(exported)) stop("Unexpected app files.")
  webr <- file.path(site, "shinylive/webr")
  packages <- readRDS(file.path(webr, "packages/metadata.rds"))
  # The runtime itself includes shiny and bslib.
  if (!all(c("ggplot2", "dplyr", "tidyr", "DT", "plotly", "htmlwidgets") %in% names(packages))) {
    stop("Missing webR dependencies. Check which packages were detected.")
  }
  for (name in names(packages)) {
    item <- packages[[name]]
    if (is.null(item$path) || !isTRUE(file.size(file.path(webr, item$path)) > 0)) {
      stop("Missing browser package: ", name)
    }
  }
  paths <- list.files(site, recursive = TRUE, full.names = TRUE, all.files = TRUE)
  size <- sum(file.size(paths))
  if (size >= 1e9) stop("The static site exceeds the project size budget.")
  message(sprintf("Verified %d app files, %d webR packages and %.1f MiB in %s.",
                  length(exported), length(packages), size / 1024^2, site))
  invisible(site)
}

build_bike_site()
