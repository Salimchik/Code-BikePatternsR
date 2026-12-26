# This list is also the allowlist for the static build.
app_files <- readLines(file.path(project_dir, "scripts/app_files.txt"))

testthat::test_that("the staged app is complete and its shared files are current", {
  testthat::expect_setequal(list.files(app_dir, recursive = TRUE), app_files)
  sources <- c("R/bike_analysis.R", "R/bike_charts.R", "data/raw/day.csv")
  copies <- c("R/bike_analysis.R", "R/bike_charts.R", "data/day.csv")
  hashes <- unname(tools::md5sum(file.path(app_dir, copies)))
  testthat::expect_false(anyNA(hashes))
  testthat::expect_identical(hashes, unname(tools::md5sum(file.path(project_dir, sources))))

  scripts <- app_files[grepl("[.]R$", app_files)]
  code <- unlist(lapply(file.path(app_dir, scripts), readLines), use.names = FALSE)
  # A drive letter starts at a word boundary. The source link uses https://.
  external <- grepl("[.][.][/\\\\]|\\b[A-Za-z]:[/\\\\]|/Users/|/home/", code)
  testthat::expect_false(any(external), info = paste(code[external], collapse = "\n"))
  testthat::expect_false(any(grepl("(crayon|bbplot|testthat|shinylive)::|install[.]packages\\(", code)))
})

testthat::test_that("DataTables is ready before simultaneous table renders", {
  assets <- htmltools::findDependencies(dashboard$bike_ui())
  names <- vapply(htmltools::resolveDependencies(assets), function(asset) asset$name, character(1))
  testthat::expect_equal(sum(names == "dt-core"), 1)
})

testthat::test_that("a standalone app loads in a fresh R process without writing outputs", {
  root <- withr::local_tempdir()
  withr::local_dir(root)
  for (dir in c("R", "data", "www")) dir.create(dir)
  testthat::expect_true(all(file.copy(file.path(app_dir, app_files), app_files)))
  before <- tools::md5sum(app_files)

  # Let Shiny source R/ itself. No functions from the test session are available.
  writeLines(c(
    'app <- shiny::shinyAppDir(".")',
    'app$onStart()',
    'stopifnot(is.function(app$serverFuncSource()))',
    'app$onStop()'
  ), "launch.R")
  rscript <- file.path(R.home("bin"), if (.Platform$OS.type == "windows") "Rscript.exe" else "Rscript")
  log <- system2(rscript, c("--vanilla", "launch.R"), stdout = TRUE, stderr = TRUE)
  testthat::expect_null(attr(log, "status"), info = paste(log, collapse = "\n"))
  testthat::expect_identical(tools::md5sum(app_files), before)
  testthat::expect_setequal(list.files(recursive = TRUE), c(app_files, "launch.R"))
  testthat::expect_false(dir.exists("output"))
})
