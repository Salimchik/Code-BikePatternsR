# BikePatternsR Testing Report

## Running the tests

Install the project packages from the [README](../README.md), then install the test dependencies once.

```r
install.packages(c("testthat", "png", "withr"))
```

Run from the project root in RStudio.

```r
source("scripts/stage_shiny_app.R")
source("tests/run_tests.R")
```

Alternatively, run `Rscript --vanilla tests/run_tests.R` in a terminal.
The test runner executes all test files in `tests/testthat/`.

## Testing methods and coverage

| Test file | Testing method | What is tested | Passed assertions |
|---|---|---|---:|
| `test-data-preparation.R` | Unit testing | Date sorting, category labels and duplicate handling | 13 |
| `test-data-properties.R` | Property-based testing | Row-order independence, rental totals and filtered data consistency | 49 |
| `test-plot-functions.R` | Unit and regression testing | Eight charts, filtered data, empty and single-day selections, and invalid inputs | 70 |
| `test-project-pipeline.R` | Integration and regression testing | All four project scripts, exported files, calculation accuracy and repeatability | 93 |
| `test-rental-statistics.R` | Unit testing | Mean, median, variance, missing values and invalid inputs | 14 |
| `test-weather-counts.R` | Unit and regression testing | Weather-group sizes and empty categories | 7 |
| `test-weather-summaries.R` | Unit testing | Grouped statistics for normal, single-day and empty groups | 5 |
| `test-shiny-analysis.R` | Unit, property and regression testing | Eight summaries for seven selections against base R, CSV references, KPI values and tie handling | 84 |
| `test-shiny-app-assets.R` | Static and integration testing | File list, paths, checksums, isolated startup and DataTables loading | 11 |
| `test-shiny-server.R` | Reactive integration testing | Filters, chart interactions, all eight download handlers, small groups, empty state, reset and cached plots | 83 |
| **Total** | | | **429** |

## Test results

On 25 December 2026, R 4.6.1 and testthat 3.3.2 passed **33 blocks and 429
assertions** (251 original and 178 dashboard checks). The suite reported zero
failures, errors, warnings or skips. Windows reported separate package startup
warnings for testthat and shiny, built under R 4.6.2. The default Windows
shell also reported a locale warning for `C.UTF-8`. Native startup was verified
in a fresh R process. The RStudio interface was not available for verification.

| Check | Expected and observed result |
|---|---|
| Original scripts | 731 × 18 prepared data. All 24 checksums matched the earlier run across the cleaned data, eight CSVs, eleven PNGs and four console logs. |
| Full selection | 731 days, 3,292,679 rentals, daily mean 4,504.35, median 4,548 and registered share 81.17%. The peak was 8,714 on 2012-09-15. |
| Weather | Group sizes 463 / 247 / 21 / 0. Pooled other weather covers 268 days. The joint table has 32 rows, including eight zero-day groups. |
| Summer 2012 | Group sizes 70 / 23 / 1 / 0. The only light rain or snow day was 2012-07-21 with 1,264 casual and 3,195 registered rentals. Variance is unavailable. |
| Filtered data | All eight summaries matched independent calculations from raw codes for full data, one year, working days, one season within a year, multiple categories, one day and no days. Numeric tolerance was `1e-10`. |

## Browser checks

Chrome passed all five tabs, click, hover, box selection, keyboard day navigation,
full screen, search, sorting, paging, empty filters and reset. All eight downloaded
CSVs matched `output/tables/` after normalising line endings. A filtered weather
CSV also matched the Summer 2012 counts and unavailable variance. Tested page
widths were 1440, 1024, 390 and 360 CSS pixels.

The local Shiny server used shiny 1.15.0, bslib 0.12.0, ggplot2 4.0.5,
dplyr 1.2.1, tidyr 1.3.2 and DT 0.34.0. Timings use Chrome at 1440 × 960
on this computer. Cold means a new browser profile with the server running.
Warm means a reload. Each load column gives the median of three trials.
Each response column gives the median / 95th percentile of ten year changes,
ending when the selection and both visible plots have updated.

| Mode | Cold | Warm | Overview | Temperature & Peaks |
|---|---:|---:|---:|---:|
| Native Shiny | 1.43 s | 1.49 s | 0.62 / 0.63 s | 1.10 / 1.27 s |
| Shinylive over local HTTP | 20.74 s | 19.68 s | 0.16 / 1.69 s | 0.27 / 2.50 s |

The timed filter changes alternated 2011 and 2012. Reusing the four rendered
plots within a browser session reduced the static medians from 1.56 and 2.57 s.
The first calculation for a new selection can still exceed the 1 and 2 s
targets. With ten trials the nearest-rank 95th percentile is the slowest sample.

## Static build

- Shinylive 0.6.0 with assets 0.11.2 produced a 103.9 MiB site with 13 app files
  and 38 webR packages. The browser used R 4.6.0, shiny 1.16.0.8000 and
  ggplot2 4.0.3. The bslib, DT, dplyr and tidyr versions matched native Shiny.
- Chrome at `/` and Edge at `/Code-BikePatternsR/` passed the same interaction
  and CSV checks. All 229 site files matched between the two paths. No app
  exceptions or HTTP errors were observed.
- webR reported PostMessage transport and full downloads of compressed lazy
  files. One duplicate `R.wasm` request was cancelled during startup. The
  other returned HTTP 200 and completed. The service worker used the project prefix.
- The workflow configuration and local archive were checked. No GitHub-hosted
  run or publication took place.

[Chrome overview](screenshots/shinylive-overview.png) ·
[Edge with Summer 2012 selected](screenshots/shinylive-summer-2012.png) ·
[Mobile weather view](screenshots/mobile-weather.png)

## Learning resources

- [CS50R Week 6 — Testing Programs](https://cs50.harvard.edu/r/notes/6/)
- [testthat documentation](https://testthat.r-lib.org/)
- [Shiny server testing](https://shiny.posit.co/r/articles/improve/server-function-testing/)
- NHL Stenden, `Week2.5 - testing` parts 1 and 2 — testing pyramid, unit, integration and acceptance testing, property-based testing and static testing.
- NHL Stenden, `testing-adventure.html` — practical exercises on testing methods and expected results.
