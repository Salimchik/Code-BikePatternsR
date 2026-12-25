# BikePatternsR

A beginner R project about daily bicycle rentals.

## Question

How are bicycle rentals related to weather, season, and working-day status?

## Data

The project uses `day.csv` from the [UCI Bike Sharing Dataset](https://archive.ics.uci.edu/dataset/275/bike+sharing+dataset).

## Requirements

The project uses R and the following packages:

- dplyr — filtering, grouping, and summarising data.
- tidyr — organising comparison tables.
- crayon — coloured console output.
- ggplot2 — building and exporting charts.

The current scripts have been checked using R 4.6.1.

Install the required packages once:

```r
install.packages(c("dplyr", "tidyr", "crayon", "ggplot2"))
```

## Running the project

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

Install the test dependencies once with `install.packages(c("testthat", "png"))`. With
the project open in RStudio, run:

```r
source("tests/run_tests.R")
```

From a terminal at the project root, run `Rscript tests/run_tests.R`.
The tests cover data preparation, rental statistics, data properties, all eight
charts, and the full project pipeline. The pipeline test runs the four scripts
in fresh R sessions in a temporary directory, reads back the exported CSVs and
PNGs, and checks that repeating the numeric analysis gives the same results.
The `png` package decodes the generated images during the tests.
See [tests/TESTING.md](tests/TESTING.md) for the testing methods and the recorded results.

## Main scripts

| File | Purpose |
|---|---|
| `R/01_load_and_inspect.R` | Inspect the original dataset and report data quality checks. |
| `R/02_clean_data.R` | Prepare dates and category labels, then save the prepared dataset. |
| `R/03_basic_analysis.R` | Calculate comparisons, display results, and export summary tables. |
| `R/04_visualize.R` | Generate the eight project charts. |
| `R/functions.R` | Provide shared functions for preparation, calculations, and console formatting. |
| `R/plot_functions.R` | Build reusable ggplot charts from the prepared data. |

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

Rental counts represent rentals, not the number of unique people.

## Current development

The current version provides console output, CSV tables, and eight charts on rental patterns.

Planned work includes an interactive Shiny application.
