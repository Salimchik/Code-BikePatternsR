# BikePatternsR Testing Report

## Running the tests

Install the project packages from the [README](../README.md), then install the test dependencies once.

```r
install.packages(c("testthat", "png", "withr", "jsonlite"))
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
| `test-shiny-server.R` | Reactive integration testing | Rapid edits with a simulated clock, filtered date navigation, eight downloads, small groups, empty state, reset and cached plots | 102 |
| `test-interactive-plots.R` | Widget and reactive regression testing | Eight Plotly outputs, raw CSV values, whole-day ticks, sample sizes, stable keys, shared axes, selection and reset | 93 |
| **Total** | | | **541** |

## Test results

On 27 December 2026, R 4.6.1 and testthat 3.3.2 passed **40 blocks and 541
assertions** (251 original, 197 dashboard and 93 interactive chart checks).
The suite reported zero failures, errors, warnings or skips. Windows reported
separate startup notices for testthat and shiny, built under R 4.6.2.
Native startup was verified in a fresh R process outside the RStudio IDE.

| Check | Expected and observed result |
|---|---|
| Original scripts | The pipeline reproduced 731 × 18 prepared data, eight CSV tables and eleven PNGs in a temporary directory. The tracked data and analysis outputs stayed unchanged. |
| Full selection | 731 days, 3,292,679 rentals, daily mean 4,504.35, median 4,548 and registered share 81.17%. The peak was 8,714 on 2012-09-15. |
| Weather | Group sizes 463 / 247 / 21 / 0. Pooled other weather covers 268 days. The joint table has 32 rows, including eight zero-day groups. |
| Summer 2012 | Group sizes 70 / 23 / 1 / 0. The only light rain or snow day was 2012-07-21 with 1,264 casual and 3,195 registered rentals. Variance is unavailable. |
| Filtered data | All eight summaries matched independent calculations from raw codes for full data, one year, working days, one season within a year, multiple categories, one day and no days. Numeric tolerance was `1e-10`. |

## Browser checks

The optional [layout test](browser/check-layout.cjs) runs separately from
the R suite. Start Shiny or the exported site as described in the README.
With Node.js, npm and Chrome installed, run these commands from the project
root in a second terminal. Replace `LOCAL_URL` with the HTTP address printed
by R. Install Playwright once. Set `BROWSER_CHANNEL=msedge` to use Edge.

```sh
npm install --prefix tests/browser --no-save --package-lock=false playwright
node tests/browser/check-layout.cjs LOCAL_URL
```

The script checks scroll limits on all five tabs, tablet navigation, mobile
table controls, keyboard selection and the first and last filtered dates.
The following checks also include separate interaction and visual reviews.

- At 1536 × 700 with 125% scaling, scrolling beyond the last card kept the
  navigation in place. The outer page and Shinylive frame had no extra
  scroll range. Wide tables scrolled independently of search and paging.
- Rapid year changes settled on the final choice. An immediate 2012 weather
  download contained 237 clear days. The one-day chart showed integer ticks.
- Chrome and Edge exercised all five tabs and eight plots, including hover,
  clicks, legend changes, linked weather dates, zoom, reset and the single-day
  and empty states. The two rider selections matched independent sums of the
  marked observations. The exact days selected by a gesture vary with plot size.
- Checked search, sorting and pagination. All eight complete CSV downloads
  matched `output/tables/` after normalising line endings. A filtered weather
  CSV matched Summer 2012, including the missing one-day variance.
- On all eight charts, End showed a tooltip and Enter pinned its details.
  After zooming on the daily, rider and temperature charts, Home, End and
  the arrow keys stayed within the visible axes. Zooming between dates
  announced an empty view. **Reset view** restored the full date range.
- Checked tap, vertical swipe and footer visibility in mobile emulation.
  All 15 cards opened and closed in full screen at 568 × 320 or 390 × 844.
  Reduced motion disabled the added fades and the Shinylive start animation.

### Performance baseline

These measurements were taken on 26 December 2026, before rapid filter
changes were grouped. Chart tabs now wait for a 120 ms pause between
edits. Reset and the Data & Methods tab apply changes immediately.

Chrome at 1440 × 960 measured the median of three fresh profiles and three
reloads over local HTTP. Response times cover ten alternating year changes
per tab, ending when the selection and both visible plots showed the new
year. The nearest-rank 95th percentile is the slowest of the ten trials.

| Mode | Fresh | Reload | Overview median / p95 | Temperature & Peaks median / p95 |
|---|---:|---:|---:|---:|
| Native Shiny | 1.76 s | 1.31 s | 374 / 440 ms | 645 / 958 ms |
| Shinylive | 22.27 s | 22.47 s | 245 / 876 ms | 365 / 2,013 ms |

The browser caches four charts within a session. The first uncached
temperature comparison took just over two seconds. Results vary by device.

## Static build

- Shinylive 0.6.0 with assets 0.11.2 produced a 114.7 MiB site with 15 app
  files and 45 webR packages. The previous build used 103.9 MiB. Both
  runtimes used plotly 4.12.1 and htmlwidgets 1.6.4.
- The local app used shiny 1.15.0, bslib 0.12.0, ggplot2 4.0.5,
  dplyr 1.2.1, tidyr 1.3.2 and DT 0.34.0. Browser R was 4.6.0.
- Chrome at `/` and Edge at `/Code-BikePatternsR/` passed the same interaction
  and CSV checks. All 236 site files matched. The service worker used the
  project prefix. Those Chrome and Edge runs reported no app exceptions,
  HTTP errors or requests to external runtime assets.
- In a separate headless Firefox profile, a cold start took over two
  minutes. Changing the year and resetting produced 731, 366 and 731 daily
  points. The Playwright-controlled Firefox session repeatedly reloaded
  during service worker activation, so the launch check ran independently.
- WebKit reached the end of all five tabs. Some tab changes triggered a
  `ResizeObserver` notification on the weather tables. The last repeat
  showed stable dimensions and no lost content. Mobile checks used
  emulated screens.
- webR reported PostMessage transport. A duplicate `R.wasm` request was
  cancelled during startup while the other returned HTTP 200 and completed.
- The workflow's publication guard was checked locally. Testing used local
  builds only. GitHub Actions and Pages were left unchanged remotely.

[Chrome overview](screenshots/shinylive-overview.png) ·
[Edge with Summer 2012 selected](screenshots/shinylive-summer-2012.png) ·
[Mobile weather view](screenshots/mobile-weather.png)

## Learning resources

- [CS50R Week 6 — Testing Programs](https://cs50.harvard.edu/r/notes/6/)
- [testthat documentation](https://testthat.r-lib.org/)
- [Shiny server testing](https://shiny.posit.co/r/articles/improve/server-function-testing/)
- NHL Stenden, `Week2.5 - testing` parts 1 and 2 — testing pyramid, unit, integration and acceptance testing, property-based testing and static testing.
- NHL Stenden, `testing-adventure.html` — practical exercises on testing methods and expected results.
