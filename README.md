# BikePatternsR

Explore 731 days of Capital Bikeshare rentals in Washington, DC, with an
interactive Shiny dashboard or reproduce the same results with four R scripts.

## Question

How do daily bicycle rentals vary across different conditions?

## Data

The project uses `day.csv` from the [Bike Sharing dataset](https://archive.ics.uci.edu/dataset/275/bike-sharing-dataset), created by Hadi Fanaee-T and published by the UCI Machine Learning Repository in 2013.

The dataset is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/). BikePatternsR prepares the daily data and produces derived summaries and visualizations.

**Dataset citation**

Fanaee-T, H. (2013). *Bike Sharing* [Dataset]. UCI Machine Learning Repository. [https://doi.org/10.24432/C5W894](https://doi.org/10.24432/C5W894).

## Requirements

The project was checked with R 4.6.1. Open `Code-BikePatternsR.Rproj` in
RStudio and run commands from the repository root.

- dplyr — filtering, grouping, and summarising data.
- tidyr — organising comparison tables.
- ggplot2 — building and exporting charts.
- shiny, bslib, htmltools and DT — dashboard, responsive controls and interactive tables.
- plotly and htmlwidgets — eight interactive charts with locally served scripts.
- crayon — coloured console output.

```r
install.packages(c("dplyr", "tidyr", "ggplot2", "shiny", "bslib", "DT", "crayon",
                   "plotly", "htmlwidgets", "htmltools"))
```

## Open the dashboard

```r
source("scripts/stage_shiny_app.R")
shiny::runApp("app", launch.browser = TRUE)
```

The first command copies two shared R files and the daily CSV into `app/`
and verifies their checksums. Run it after a fresh checkout and after editing
the shared sources. The app can then run from that folder alone. Stop Shiny
with the Stop button in RStudio or Ctrl+C in a terminal.

Hover over a mark for a quick reading. Click or tap it to keep the details
below the chart. The sidebar filters control the whole dashboard, including
the tables and CSVs. **Reset view** clears the current chart's zoom, series
changes and selection. **Reset filters** restores all days and chart views.

| Tab | Try this |
|---|---|
| Overview | Zoom into the daily line, pan along the dates and use Previous or Next to step through the filtered days. Toggle a year in the monthly chart or select a month to compare both years and sample sizes. |
| Weather & Seasons | Highlight a weather category. Select a season's bar to update the comparison below. A point highlights the same date in both rider panels. The comparison season applies only to this chart. |
| Rider Patterns | Toggle rider types by weekday. Use Box or Lasso on the scatter plot to count selected days and see their average. The two panels zoom together. |
| Temperature & Peaks | Toggle weather categories or zoom into a shared temperature range. Each row keeps a common rental scale. Highlighting one rider type in the stacked bars preserves the totals and ranking. |
| Data & Methods | Search and sort any of eight summaries. Download CSV saves the complete filtered summary at the original precision. |

On touch screens, activate a tool before dragging and tap it again to return
to page scrolling. On a phone, choose **Filters** to change the selection
and **Back to charts** to return. Wide tables scroll sideways while search
and paging stay in view. With the keyboard, focus a chart with Tab, explore with
Left / Right or Home / End, and press Enter to pin details. Escape dismisses
the tooltip or closes full screen. The dashboard honours the device's
reduced-motion setting. Refreshing the page starts a new session.

**Example.** Choose **2012** and leave only **Summer** checked. Of 94 days,
70 were clear, 23 misty or cloudy and one had light rain or snow. Selecting
that weather alone shows 21 July with 1,264 casual and 3,195 registered
rentals. One day has no sample variance. Clear all weather options to see an
empty selection, then choose **Reset filters** to recover 731 days and
3,292,679 rentals.

## Reproduce the original analysis

1. Open `Code-BikePatternsR.Rproj` in RStudio.
2. Run the following commands in the Console:

```r
source("R/01_load_and_inspect.R")
source("R/02_clean_data.R")
source("R/03_basic_analysis.R")
source("R/04_visualize.R")
```

The visualisation script reads the prepared CSV created by the preparation script. All file paths are relative to the project folder.

The shared functions are loaded automatically by the scripts.

## Running the tests

Install the test dependencies once with `install.packages(c("testthat", "png", "withr", "jsonlite"))`.
Run the suite from the project root in RStudio.

```r
source("tests/run_tests.R")
```

From a terminal at the project root, run `Rscript --vanilla tests/run_tests.R`.
The tests cover data preparation, rental statistics, data properties, all eight
charts, and the full project pipeline. The pipeline test runs the four scripts
in fresh R sessions in a temporary directory, reads back the exported CSVs and
PNGs, and checks that repeating the numeric analysis gives the same results.
The `png` package decodes the generated images during the tests.
See [tests/TESTING.md](tests/TESTING.md) for the results and an optional
[browser layout test](tests/TESTING.md#browser-checks) for both runtimes.

## Static site with Shinylive

The verified 114.7 MiB build uses R 4.6.0 in the browser. The loading screen
shows progress while webR starts and loads the packages. Four charts reuse
cached results within the current session. See the [browser results and package
versions](tests/TESTING.md#static-build), [Chrome overview](tests/screenshots/shinylive-overview.png)
and [Summer 2012 in Edge](tests/screenshots/shinylive-summer-2012.png).

The browser runs R locally through webR. To preview an existing build, run
`httpuv::runStaticServer("build/site/")` from the project root and open
the printed HTTP address. Opening `index.html` directly bypasses the service
worker. The first browser load takes longer than native Shiny.

For a fresh build, install the build tools once. The verified combination uses
shinylive 0.6.0 with assets 0.11.2. The archived carrier version matches the
browser binary. These extra packages stay in a local, Git-ignored library.

```r
lib <- "build/r-library"
dir.create(lib, recursive = TRUE, showWarnings = FALSE)
.libPaths(c(lib, .libPaths()))
install.packages(c("shinylive", "lobstr", "mirai", "nanonext"), lib = lib)
install.packages(
  "https://cloud.r-project.org/src/contrib/Archive/carrier/carrier_0.3.0.4.tar.gz",
  lib = lib, repos = NULL, type = "source"
)
```

In a new R session at the project root, run

```r
source("scripts/export_shinylive.R")
httpuv::runStaticServer("build/site/")
```

The export command also works as `Rscript --vanilla scripts/export_shinylive.R`.
It stages the shared files, bundles only [the app file list](scripts/app_files.txt),
fetches webR binaries and checks the resulting files. The build needs network
access. Daily data and app source code in the static site are visible to visitors.

The [manual workflow](.github/workflows/shinylive.yml) installs the build
and test packages, stages the app, runs the tests, exports the site and packages
only `build/site/`. Its **publish** option defaults to off. Publication requires
a separate decision, GitHub Pages configured for GitHub Actions and a manual
run from the default branch with **publish** enabled.
See [Shinylive export](https://posit-dev.github.io/r-shinylive/reference/export.html)
and [GitHub Pages workflows](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages).

## Main scripts

| File | Purpose |
|---|---|
| `R/01_load_and_inspect.R` | Inspect the original dataset and report data quality checks. |
| `R/02_clean_data.R` | Prepare dates and category labels, then save the prepared dataset. |
| `R/03_basic_analysis.R` | Calculate comparisons, display results, and export summary tables. |
| `R/04_visualize.R` | Generate the eight project charts. |
| `R/bike_analysis.R`, `R/bike_charts.R` | Shared data preparation, eight summaries and eight plots. Edit these source files when changing the analysis. |
| `R/functions.R`, `R/plot_functions.R` | Load the shared functions and supply console formatting and the PNG theme. |
| `app/app.R`, `app/R/` | Load the data once, build the interface and update plots, details, tables and downloads from the same filtered days. |
| `app/R/plots.R`, `app/R/interactive_plots.R` | Turn shared chart data into Plotly views with linked axes, tooltips and stable observation keys. |
| `app/www/` | Local styles, keyboard controls, zoom, series highlighting, mobile navigation and a CSV download helper for webR. |

## Generated outputs

The preparation script saves:

```text
data/processed/bike_clean.csv
```

The prepared dataset contains 731 daily records and 18 columns.

The analysis script saves eight CSV files in `output/tables/`:

| File | Contents |
|---|---|
| `day_type_summary.csv` | Working days compared with weekends and holidays. |
| `weather_group_summary.csv` | Days, mean, median and sample variance for clear and other weather. |
| `season_summary.csv` | Average daily rentals by season. |
| `weather_summary.csv` | Days, mean, median and sample variance for each weather category. |
| `user_type_summary.csv` | Average daily rentals by user category. |
| `season_day_type_comparison.csv` | Day types compared within each season. |
| `top5_days.csv` | The five days with the highest rental counts. |
| `season_weather_user_summary.csv` | Days, mean, median and sample variance by season, weather and user type. |

Generated CSV files are updated when the corresponding script is run again.

Statistics are displayed with two decimal places in the console. The CSV exports retain additional numerical precision.

The visualisation script saves eleven PNGs in `output/figures/`:

- `01_daily_rentals_over_time.png` shows the number of rentals recorded on each date.
- `02_monthly_rentals_by_year.png` compares average daily rentals for the same calendar month in 2011 and 2012, with separate panels for casual and registered users.
- `03_days_by_season_weather.png` shows how many days each season and weather combination contains.
- `04_average_rentals_by_weekday.png` compares average daily rentals for casual and registered users from Monday to Sunday.
- `05_rentals_by_day_type.png` plots paired daily rental counts for working days and for weekends or holidays, on matching scales.
- The four `06_rentals_by_weather_<season>.png` charts show daily rentals by weather for casual and registered users in each season.
- `07_rentals_by_temperature.png` plots daily rentals against normalized temperature by season and weather, with rows for total, casual, and registered rentals.
- `08_top5_rental_days.png` ranks the five busiest days and splits each total into casual and registered rentals.

The charts use the
[BBC theme from bbplot](https://github.com/bbc/bbplot) when installed and use
`ggplot2::theme_classic()` as the fallback.

## Data checks and interpretation

The inspection script checks:

- Missing values.
- Duplicate dates.
- Duplicate record identifiers.
- Whether casual and registered rentals add up to total rentals.

The weather tables count matching daily records in `days`. Their statistics use
the available rental counts. Groups without observations have zero days and
unavailable statistics. Sample variance requires at least two known rental
counts. The console displays unavailable statistics as `No data` and the CSV
contains `NA`.

Use chart 3 to check the number of days in each season and weather group. Chart 6
shows the daily rental counts behind the mean, median and variance for the two
user types in each season. The user types refer to the same set of days.

One person can rent several times. Registered share divides registered
rentals by all rentals in the selection. Comparisons describe historical
associations. Season, weather and the types of day can vary together.
